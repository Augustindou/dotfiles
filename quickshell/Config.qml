// User choices. Change things here rather than in the components.

pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // Clock: one fixed format, Qt.formatDateTime syntax.
    // https://doc.qt.io/qt-6/qml-qtqml-qt.html#formatDateTime-method
    readonly property string clockFormat: "ddd d MMM  HH:mm"

    // Workspaces shown in the bar: 1 to this number.
    readonly property int workspaceCount: 9

    // Volume change per scroll notch (0.05 = 5%), and the maximum (1.0 = 100%).
    readonly property real volumeStep: 0.05
    readonly property real volumeMax: 1.0

    // Stopgap until the shell has its own popups: TUIs open in a terminal with
    // this class, which Hyprland floats (window rule on class "TUI.float").
    readonly property list<string> terminal: ["ghostty", "--class=TUI.float", "-e"]

    // Full command to run a TUI in the floating terminal, for
    // Quickshell.execDetached(Config.tui("nmtui")).
    function tui(program) {
        return terminal.concat([program]);
    }
}
