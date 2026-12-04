// Workspace numbers, styled like Omarchy's bar: plain text in the bar's
// foreground, empty workspaces dimmed, and the one shown on this screen drawn
// as a square glyph instead of its number. Click to switch.

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.services

Row {
    id: root

    // The screen of the bar this sits in, to know which workspace it shows.
    required property ShellScreen screen
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    spacing: 1

    Repeater {
        model: HyprlandService.workspaceIds

        Item {
            id: slot

            required property int modelData
            readonly property bool shown: root.monitor !== null && root.monitor.activeWorkspace !== null && root.monitor.activeWorkspace.id === modelData
            readonly property bool occupied: HyprlandService.occupied(modelData)

            implicitWidth: 20
            implicitHeight: Theme.barHeight
            opacity: occupied || shown ? 1 : 0.5

            BarText {
                anchors.centerIn: parent
                text: slot.shown ? Icons.workspaceShown : slot.modelData
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: HyprlandService.focus(slot.modelData)
            }
        }
    }
}
