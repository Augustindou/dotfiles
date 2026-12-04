// Workspace buttons: only those with windows, plus the visible ones.
// The focused one is filled with the accent color. Click to switch.

import QtQuick
import qs
import qs.services

Row {
    spacing: 2

    Repeater {
        model: HyprlandService.workspaces

        Rectangle {
            id: button

            required property var modelData
            readonly property bool focused: modelData.focused

            implicitWidth: Math.max(Theme.pillHeight, label.implicitWidth + Theme.padding)
            implicitHeight: Theme.pillHeight
            radius: Theme.radius

            color: {
                if (focused) {
                    return Theme.accent;
                }
                if (mouse.containsMouse) {
                    return Theme.selection;
                }
                return "transparent";
            }

            BarText {
                id: label

                anchors.centerIn: parent
                text: button.modelData.id
                font.bold: button.focused
                // Shown on another monitor but not focused: plain foreground.
                // Only has windows: muted.
                color: {
                    if (button.focused) {
                        return Theme.darkerBackground;
                    }
                    if (button.modelData.active) {
                        return Theme.foreground;
                    }
                    return Theme.muted;
                }
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: HyprlandService.focus(button.modelData)
            }
        }
    }
}
