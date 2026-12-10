// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/notifications/Service.qml
// (whose engine began as Omapager, Copyright (c) 2026 Neil Jagdish Patel, MIT,
// github.com/omacom/omapager).
//
// The notification daemon (replaces mako): Quickshell's NotificationServer
// owns org.freedesktop.Notifications, and the toasts stack in the top-right
// corner of the focused screen, under the bar.
//
// Kept from Omarchy: the defensive snapshot of each notification (Store.js),
// the safe markup subset (Markup.js, Security.js), in-place replacement
// (replaces_id), urgency-based lifetimes, the click (sender's default action,
// else the sender's window), the sender's other actions as buttons, Do Not
// Disturb, and the history replay.
// Dropped: stacked decks and their animation clock, keyboard mode, code copying, link / source detection, history on disk, the
// fullscreen step-aside, Omarchy's own hints.
//
// Driven from shell.qml's IPC (dismissNotification, dismissAllNotifications,
// notificationHistory, toggleDnd).

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs
import qs.commons

import "Store.js" as Store
import "Security.js" as Security

Item {
  id: service

  // ------------------------------------------------------------- displays
  //
  // The stack lands on the focused output and stays there until it empties.
  property string deckDisplayName: ""
  readonly property string focusedDisplayName: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
  readonly property var targetScreen: {
    var screens = Quickshell.screens
    var want = deckDisplayName || focusedDisplayName
    for (var i = 0; i < screens.length; i++)
      if (screens[i].name === want) return screens[i]
    return screens.length ? screens[0] : null
  }
  function pinDeckDisplay() {
    if (toasts.count === 0) deckDisplayName = focusedDisplayName
  }

  // ------------------------------------------------------------- quiet
  //
  // Not persisted: a reload lifts it.
  property bool doNotDisturb: false

  readonly property int gap: Style.space(6)
  readonly property int notificationWidth: Style.space(380)

  // ------------------------------------------------------------- lifetime
  readonly property int lowDuration: 5000
  readonly property int normalDuration: 8000
  readonly property int maxDuration: 30000

  // Critical waits for you. Everything else gets at least its urgency's
  // minimum, stretched up to 30s when the sender asks for longer.
  function durationFor(urgency, requested) {
    if (urgency === NotificationUrgency.Critical) return 0
    var base = urgency === NotificationUrgency.Low ? lowDuration : normalDuration
    return Math.min(maxDuration, Math.max(base, requested > 0 ? requested : 0))
  }

  // ------------------------------------------------------------- state
  //
  // Live Notification objects stay in a JS map, never the model: a QObject in a
  // ListModel role dangles once the server destroys it and crashes the next read.
  property var refs: ({})
  property int keySeed: 0

  ListModel {
    id: toasts
    onCountChanged: if (count === 0) service.deckDisplayName = ""
  }

  readonly property int count: toasts.count

  // Closed rows, newest first, in memory only.
  property var history: []
  readonly property int historyLimit: 50

  // One clock the cards' relative times hang off, rather than a timer per card.
  property double nowTick: Date.now()
  Timer {
    interval: 20000
    repeat: true
    triggeredOnStart: true
    running: toasts.count > 0
    onTriggered: service.nowTick = Date.now()
  }

  // Our own identity: the sender's id is reused by replaces_id.
  function nextKey() {
    keySeed += 1
    return "n" + Date.now().toString(36) + keySeed.toString(36)
  }

  function rowIndexFor(key) {
    for (var i = 0; i < toasts.count; i++)
      if (toasts.get(i).key === key) return i
    return -1
  }

  // id 0 means "a new notification", not "replace the one with id 0".
  function keyForOriginal(id) {
    if (!id) return ""
    for (var key in refs)
      if (refs[key] && refs[key].id === id) return key
    return ""
  }

  // ------------------------------------------------------------- arrival
  function handleNotification(notification) {
    // Replacements reuse the same card.
    var key = keyForOriginal(notification.id) || nextKey()
    var row = Store.snapshot(notification, key, NotificationUrgency)
    row.duration = durationFor(notification.urgency, row.expireTimeout)

    // Otherwise the object is destroyed when this handler returns.
    notification.tracked = true
    if (refs[key] !== notification) {
      refs[key] = notification
      watchNotification(notification, key)
    }

    // Quiet still records it, straight to history; critical gets through.
    if (doNotDisturb && notification.urgency !== NotificationUrgency.Critical) {
      record(row)
      release(key)
      return
    }

    showRow(row)
  }

  function watchNotification(notification, key) {
    notification.closed.connect(function() {
      if (service.refs[key] !== notification) return
      delete service.refs[key]
      // The sender withdrew it (or it was closed here, which already removed it).
      var at = service.rowIndexFor(key)
      if (at >= 0) toasts.remove(at)
    })
    // A replaces_id update mutates this QObject and emits its property signals;
    // snapshot once after the whole update rather than once per field.
    var queued = false
    var refresh = function() {
      queued = false
      if (service.refs[key] === notification) service.handleNotification(notification)
    }
    var schedule = function() {
      if (queued) return
      queued = true
      Qt.callLater(refresh)
    }
    var signals = [notification.summaryChanged, notification.bodyChanged,
                   notification.appIconChanged, notification.imageChanged,
                   notification.urgencyChanged, notification.expireTimeoutChanged]
    for (var i = 0; i < signals.length; i++) signals[i].connect(schedule)
  }

  // Qt.callLater: mutating the model while a Repeater is mid-incubation
  // crashes in QV4::Object::insertMember.
  function showRow(row) {
    Qt.callLater(function() {
      var at = service.rowIndexFor(row.key)
      if (at >= 0) {
        Store.applyTo(toasts, at, row)      // an update, in place
      } else {
        service.pinDeckDisplay()
        toasts.insert(0, row)
      }
    })
  }

  // Let go of the sender's object. Untracking tells it the notification
  // closed, which is when Chromium deletes the avatar it handed us.
  function release(key, reason) {
    var ref = refs[key]
    if (!ref) return
    // Clear identity before invoking the QObject: its close signal can run
    // synchronously.
    delete refs[key]
    try {
      if (reason === "expired") ref.expire()
      else if (reason) ref.dismiss()
      else ref.tracked = false
    } catch (e) {}
  }

  function record(row) {
    // The transient hint asks not to be kept.
    if (row.transient || row.restored) return
    var entry = {}
    for (var k in row) entry[k] = row[k]
    history = [entry].concat(history).slice(0, historyLimit)
  }

  // ------------------------------------------------------------- departure
  function closeToast(key, reason) {
    var at = rowIndexFor(key)
    if (at < 0) return
    record(toasts.get(at))
    toasts.remove(at)
    release(key, reason || "dismissed")
  }

  function dismissNewest() {
    if (toasts.count === 0) return false
    closeToast(toasts.get(0).key, "dismissed")
    return true
  }

  function clearAll() {
    var keys = []
    for (var i = 0; i < toasts.count; i++) keys.push(toasts.get(i).key)
    for (var j = 0; j < keys.length; j++) closeToast(keys[j], "dismissed")
    return keys.length
  }

  // The sender process's own window: the one identity that is never a guess.
  function windowForPid(pid) {
    var want = Number(pid || 0)
    if (!want) return ""
    var list = Hyprland.toplevels ? Hyprland.toplevels.values : []
    for (var i = 0; i < list.length; i++) {
      var ipc = list[i].lastIpcObject
      if (ipc && Number(ipc.pid) === want) return String(ipc.address || "")
    }
    return ""
  }

  // A click: the sender's default action, else its window.
  function activate(key) {
    var at = rowIndexFor(key)
    if (at < 0) return
    var row = toasts.get(at)
    var ref = refs[key]
    var handled = false
    var actions = (ref && ref.actions) || []
    for (var i = 0; i < Math.min(actions.length, Security.MAX_ACTIONS); i++) {
      if (String(actions[i].identifier) === "default") {
        try { actions[i].invoke(); handled = true } catch (e) {}
        break
      }
    }
    if (!handled) {
      var address = windowForPid(row.senderPid)
      // By address, because a class is not an identity.
      if (/^0x[0-9a-f]+$/i.test(address))
        Hyprland.dispatch('hl.dsp.focus({window = hl.get_window("address:' + address + '")})')
    }
    closeToast(key, handled ? "" : "dismissed")
  }

  // A button: the sender's action of that identifier.
  function invokeAction(key, identifier) {
    var ref = refs[key]
    var actions = (ref && ref.actions) || []
    for (var i = 0; i < Math.min(actions.length, Security.MAX_ACTIONS); i++) {
      if (String(actions[i].identifier) === identifier) {
        try { actions[i].invoke() } catch (e) {}
        break
      }
    }
    closeToast(key, "")
  }

  // ------------------------------------------------------------- history replay
  //
  // The last few come back as restored rows: no live sender, a short grace.
  readonly property int replayCount: 6

  function replayHistory() {
    var rows = history.slice(0, replayCount)
    for (var i = rows.length - 1; i >= 0; i--) showRow(Store.restored(rows[i], nextKey()))
    return rows.length
  }

  // ------------------------------------------------------------- server
  NotificationServer {
    id: server
    keepOnReload: false
    imageSupported: true
    actionsSupported: true
    bodyMarkupSupported: true
    bodyHyperlinksSupported: true
    persistenceSupported: true

    onNotification: function(notification) { service.handleNotification(notification) }
  }

  // ------------------------------------------------------------- surface
  //
  // Full height and constant width, so the buffer is allocated once; the mask
  // makes everything outside the cards click-through.
  PanelWindow {
    id: surface
    screen: service.targetScreen
    visible: toasts.count > 0 && service.targetScreen !== null
    color: "transparent"

    WlrLayershell.namespace: "shell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors { top: true; bottom: true; right: true }
    implicitWidth: service.notificationWidth + Style.gapsOut * 2 + Style.space(10)

    mask: Region { item: deck }

    Item {
      id: deck
      anchors.right: parent.right
      anchors.rightMargin: Style.gapsOut * 2
      y: Theme.barHeight + Style.gapsOut * 2
      width: service.notificationWidth
      height: Math.min(list.contentHeight, surface.height - y)

      ListView {
        id: list
        anchors.fill: parent
        model: toasts
        spacing: service.gap
        interactive: false

        add: Transition {
          NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Style.duration(250); easing.type: Easing.OutCubic }
          NumberAnimation { property: "x"; from: Style.space(24); to: 0; duration: Style.duration(250); easing.type: Easing.OutCubic }
        }
        remove: Transition {
          NumberAnimation { property: "opacity"; to: 0; duration: Style.duration(200); easing.type: Easing.OutCubic }
        }
        // Also finishes the fade and slide of a card whose own arrival was
        // cut short by the next one, or it stays half transparent.
        displaced: Transition {
          NumberAnimation { property: "y"; duration: Style.duration(200); easing.type: Easing.OutCubic }
          NumberAnimation { property: "opacity"; to: 1; duration: Style.duration(200) }
          NumberAnimation { property: "x"; to: 0; duration: Style.duration(200) }
        }

        delegate: Toast {
          required property var model
          row: model
          width: list.width
          now: service.nowTick
          onExpired: service.closeToast(model.key, "expired")
          onActivated: service.activate(model.key)
          onActionPicked: function(identifier) { service.invokeAction(model.key, identifier) }
          onDismissed: service.closeToast(model.key, "dismissed")
        }
      }
    }
  }
}
