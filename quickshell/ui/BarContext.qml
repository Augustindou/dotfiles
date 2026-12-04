pragma Singleton
// The `bar` object the ported Omarchy panels expect (they were written as
// widgets of Omarchy's bar). This is the small part of that API they use,
// backed by our Theme and our bar/Bar.qml. One object for all screens, as in
// Omarchy.

import QtQuick
import Quickshell
import qs

QtObject {
  id: root

  // Colors and font the panels draw with.
  readonly property color foreground: Theme.foreground
  readonly property color barForeground: Theme.foreground
  readonly property color background: Theme.background
  readonly property color urgent: Theme.red
  readonly property string fontFamily: Theme.fontFamily

  // Geometry: our bar is a top bar of Theme.barHeight on every screen.
  readonly property string position: "top"
  readonly property int barSize: Theme.barHeight
  function barSizeFor(screenName) {
    return barSize
  }

  // ---- Panels and pills, registered by bar/Bar.qml -----------------------

  // Every panel instance (one per screen per kind), in bar order.
  property var panels: []
  // Pills, so a click on the bar while a panel is open reaches them.
  property var clickTargets: []
  // Overlays that panels summon by id (the Wi-Fi QR code).
  property var overlays: ({})

  function registerPanel(panel) {
    panels = panels.concat([panel])
  }

  function unregisterPanel(panel) {
    panels = panels.filter(p => p !== panel)
  }

  function registerClickTarget(target) {
    if (clickTargets.indexOf(target) === -1) clickTargets = clickTargets.concat([target])
  }

  function unregisterClickTarget(target) {
    clickTargets = clickTargets.filter(t => t !== target)
  }

  function targetBelongsToWindow(target, window) {
    return !!target && !!window && target.barWindow === window
  }

  // All instances of one panel kind (the Bluetooth panel uses this to hand
  // its scan over between screens).
  function moduleWidgets(moduleName) {
    return panels.filter(p => p.moduleName === moduleName)
  }

  // Tab / Shift+Tab inside a panel: open the next / previous one on the same
  // screen.
  function switchPanelFrom(owner, direction) {
    const sameScreen = panels.filter(p => p.screenName === owner.screenName)
    const index = sameScreen.indexOf(owner)
    if (index === -1 || sameScreen.length < 2) return false
    const next = sameScreen[(index + direction + sameScreen.length) % sameScreen.length]
    next.open()
    return true
  }

  // ---- One popup open at a time ------------------------------------------

  property var activePopout: null
  property var popoutCard: null

  function requestPopout(owner) {
    if (activePopout === owner) return
    if (activePopout) {
      if ("closeForPopoutSwitch" in activePopout) activePopout.closeForPopoutSwitch()
      else if ("close" in activePopout) activePopout.close()
    }
    activePopout = owner
  }

  function releasePopout(owner) {
    if (activePopout === owner) activePopout = null
  }

  // Lets a panel opening right after another start its card where the last
  // one stood (Omarchy's morph between panels).
  function notePopoutCard(card) {
    popoutCard = card
  }

  function popoutCardFor(owner) {
    if (!popoutCard || popoutCard.screen !== owner.screenName) return null
    return popoutCard
  }

  function closeAll() {
    if (activePopout && "close" in activePopout) activePopout.close()
  }

  // ---- What panels ask of Omarchy's shell -------------------------------

  readonly property QtObject shell: QtObject {
    // Omarchy opens other plugins by id. We only have the Wi-Fi QR code;
    // other ids (the OSD, the speed test) are ignored.
    function summon(id, payload) {
      const overlay = root.overlays[id]
      if (overlay) overlay.open(payload)
    }
  }

  function registerOverlay(id, overlay) {
    const next = Object.assign({}, overlays)
    next[id] = overlay
    overlays = next
  }

  function run(command) {
    Quickshell.execDetached(["sh", "-c", command])
  }
}
