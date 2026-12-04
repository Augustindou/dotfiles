// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/Ui/Panel.qml
// Trimmed: no per-panel IPC target (shell.qml's IpcHandler opens panels) and
// no plugin settings. `anchorItem` is the bar pill the popup hangs under.
import QtQuick
import qs.commons
import qs.commons as Commons

// Base item for the popup panels: owns the open/close state; the panels own
// keyboard navigation and content.
Item {
  id: root

  property QtObject bar: null
  property Item anchorItem: null
  property string screenName: "" // set by the bar hosting this panel
  property string moduleName: ""
  property alias controller: panelController
  property bool popoutSwitching: false
  property bool popoutSwitchClosing: false

  readonly property bool opened: panelController.open
  readonly property color barForeground: bar ? bar.barForeground : Commons.Color.foreground

  function open() { panelController.show() }
  function close() { panelController.hide() }
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(function() { popoutSwitchClosing = false })
  }
  function toggle() { opened ? close() : open() }
  function switchPanel(direction) {
    if (bar && typeof bar.switchPanelFrom === "function") return bar.switchPanelFrom(root, direction)
    return false
  }

  PanelController {
    id: panelController
  }
}
