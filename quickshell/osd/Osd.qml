// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/osd/Osd.qml
//
// Volume, microphone mute and brightness popup. Omarchy's keys call an IPC
// function to show it; here the media keys run wpctl / brightnessctl directly
// (hypr/bindings.lua) and the OSD reacts to the changes itself:
//   - PipeWire volume / mute of the default output, mute of the default input
//   - /sys/class/backlight/<device>/actual_brightness (the kernel notifies
//     inotify watchers on every change)
// Dropped: the IPC target, media / power / keyboard messages, I18n numbers.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.commons
import qs.commons as Commons
import qs.ui
import "Model.js" as Model

Item {
  id: root

  property bool opened: false
  property string icon: ""
  property string message: ""
  property string iconKey: ""
  property int value: 0
  property int maxValue: 100
  property bool hasProgress: true
  readonly property int duration: 1200

  // The card is built out of measured columns instead of fixed widths, so it
  // keeps exactly `pad` between border and content on every side.
  readonly property int pad: Style.space(16)
  readonly property int gap: Style.space(16)
  // A glyph next to a message reads airier than it measures; text takes two
  // thirds of the gap.
  readonly property int messageGap: Math.round(root.gap * 2 / 3)
  readonly property int barWidth: Style.space(142)
  readonly property int maxMessageWidth: Style.space(190)

  // Nerd Font glyphs draw outside their cell, so the icon column is measured
  // by ink. Progress OSDs pin it to the widest glyph so the bar doesn't shift.
  readonly property int iconInkWidth: Math.ceil(iconMetrics.tightBoundingRect.width)
  readonly property int iconWidth: root.hasProgress
    ? Math.max(root.iconInkWidth, Math.ceil(widestIconMetrics.tightBoundingRect.width))
    : root.iconInkWidth
  // The readout is as wide as "100%" so the digits don't jitter.
  readonly property int valueWidth: Math.ceil(Math.max(valueMetrics.advanceWidth, messageMetrics.advanceWidth))
  readonly property int messageWidth: Math.min(Math.ceil(messageMetrics.advanceWidth), root.maxMessageWidth)
  readonly property int contentWidth: root.hasProgress
    ? root.iconWidth + root.gap + root.barWidth + root.gap + root.valueWidth
    : (root.message === "" ? root.iconWidth : root.iconWidth + root.messageGap + root.messageWidth)

  function show(iconName, text, level) {
    // The audio panel has its own slider; don't cover it with the OSD.
    if (BarContext.activePopout !== null) return
    var next = Model.stateForShow(iconName, text || "", level === undefined ? "" : String(level), 100)
    // Update before opening so a fresh OSD starts at its new value; only
    // updates while it stays open animate the bar.
    root.iconKey = next.iconKey
    root.maxValue = next.maxValue
    root.hasProgress = next.hasProgress
    root.value = next.value
    root.message = next.message
    root.icon = next.icon
    root.opened = true
    hideTimer.restart()
  }

  Timer {
    id: hideTimer
    interval: root.duration
    onTriggered: root.opened = false
  }

  // ---- What triggers it ---------------------------------------------------

  // PipeWire reports the current values as soon as a node is tracked, and
  // again when the default device changes: only changes on the same device
  // after a short settle count as a key press.
  property var watchedSink: null
  property var watchedSource: null
  property bool armed: false
  Timer { id: armTimer; interval: 1500; running: true; onTriggered: root.armed = true }

  function sameSink() {
    if (AudioService.sink !== watchedSink) { watchedSink = AudioService.sink; return false }
    return armed
  }

  function sameSource() {
    if (AudioService.source !== watchedSource) { watchedSource = AudioService.source; return false }
    return armed
  }

  function showVolume() {
    var percent = Math.round(AudioService.volume * 100)
    show(AudioService.muted ? "volume-muted" : "volume", "", percent)
  }

  Connections {
    target: AudioService
    function onVolumeChanged() { if (root.sameSink() && AudioService.ready) root.showVolume() }
    function onMutedChanged() { if (root.sameSink() && AudioService.ready) root.showVolume() }
    function onMicMutedChanged() {
      if (root.sameSource() && AudioService.micReady)
        root.show(AudioService.micMuted ? "microphone-muted" : "microphone", AudioService.micMuted ? "Muted" : "Unmuted")
    }
  }

  // The first backlight, as brightnessctl picks it. None on a desktop.
  property string backlight: ""
  property int maxBrightness: 0
  property bool brightnessLoaded: false

  Process {
    running: true
    command: ["sh", "-c", "ls /sys/class/backlight 2>/dev/null | head -n1"]
    stdout: StdioCollector {
      onStreamFinished: root.backlight = text.trim()
    }
  }

  FileView {
    path: root.backlight ? "/sys/class/backlight/" + root.backlight + "/max_brightness" : ""
    printErrors: false
    onLoaded: root.maxBrightness = parseInt(text(), 10) || 0
  }

  FileView {
    path: root.backlight ? "/sys/class/backlight/" + root.backlight + "/actual_brightness" : ""
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      // The first read is the level at startup, not a change.
      if (!root.brightnessLoaded) { root.brightnessLoaded = true; return }
      var level = parseInt(text(), 10)
      if (root.maxBrightness > 0 && level >= 0)
        root.show("brightness", "", Math.round(100 * level / root.maxBrightness))
    }
  }

  // ---- The card -------------------------------------------------------------

  TextMetrics {
    id: messageMetrics
    font.family: Style.font.family
    font.bold: true
    font.pixelSize: Style.font.title
    text: root.message
  }

  TextMetrics {
    id: valueMetrics
    font: messageMetrics.font
    text: "100%"
  }

  TextMetrics {
    id: iconMetrics
    font.family: Style.font.family
    font.pixelSize: Style.font.displayLarge
    text: root.icon
  }

  TextMetrics {
    id: widestIconMetrics
    font: iconMetrics.font
    text: Model.widestIcon
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    shownKeyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "shell-osd"
    // Visual only: an empty input region, so it never blocks clicks.
    mask: Region {}

    BorderSurface {
      id: card
      width: card.borderLeft + root.pad + root.contentWidth + root.pad + card.borderRight
      height: card.borderTop + root.pad + Style.font.displayLarge + root.pad + card.borderBottom
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.space(67)
      color: Commons.Color.background
      borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Math.max(1, Style.space(2)))
      radius: Style.cornerRadius
      opacity: root.opened ? 1 : 0

      Row {
        anchors.fill: parent
        anchors.topMargin: card.borderTop + root.pad
        anchors.rightMargin: card.borderRight + root.pad
        anchors.bottomMargin: card.borderBottom + root.pad
        anchors.leftMargin: card.borderLeft + root.pad
        spacing: root.hasProgress ? root.gap : root.messageGap
        Item {
          width: root.iconWidth
          height: parent.height
          Text {
            textFormat: Text.PlainText
            x: Math.round((root.iconWidth - root.iconInkWidth) / 2 - iconMetrics.tightBoundingRect.x)
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            font: iconMetrics.font
            color: Commons.Color.popups.text
          }
        }
        Rectangle {
          visible: root.hasProgress
          width: root.barWidth
          height: Math.max(Style.space(6), Style.spacing.sm)
          anchors.verticalCenter: parent.verticalCenter
          color: Util.alpha(Commons.Color.popups.text, 0.45)
          Rectangle {
            anchors.left: parent.left
            height: parent.height
            width: parent.width * (root.hasProgress ? root.value / root.maxValue : 0)
            color: Commons.Color.accent

            Behavior on width {
              enabled: root.opened
              NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
            }
          }
        }
        Text {
          textFormat: Text.PlainText
          visible: root.message !== ""
          width: root.hasProgress ? root.valueWidth : root.messageWidth
          horizontalAlignment: root.hasProgress ? Text.AlignRight : Text.AlignLeft
          anchors.verticalCenter: parent.verticalCenter
          text: root.message
          font: messageMetrics.font
          color: Commons.Color.popups.text
          elide: Text.ElideRight
          maximumLineCount: 1
        }
      }
    }
  }
}
