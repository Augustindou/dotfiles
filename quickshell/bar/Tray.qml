// The system tray: every app's tray icon, always shown, no overflow.
// Left click: the app's main action (or its menu, if that is all it has).
// Right click: its menu. Scroll: passed to the app.

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs

Row {
    id: root

    spacing: 2

    Repeater {
        model: SystemTray.items

        Rectangle {
            id: entry

            required property SystemTrayItem modelData

            implicitWidth: Theme.pillHeight
            implicitHeight: Theme.pillHeight
            radius: Theme.radius
            color: mouse.containsMouse ? Theme.selection : "transparent"

            function openMenu() {
                const window = QsWindow.window;
                const pos = entry.mapToItem(window.contentItem, 0, entry.height);
                entry.modelData.display(window, pos.x, pos.y);
            }

            Image {
                anchors.centerIn: parent
                width: Theme.iconSize
                height: Theme.iconSize
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                fillMode: Image.PreserveAspectFit
                source: entry.modelData.icon
            }

            MouseArea {
                id: mouse

                property int wheelAccumulator: 0

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                onClicked: event => {
                    const item = entry.modelData;
                    if (event.button === Qt.RightButton || (item.onlyMenu && item.hasMenu)) {
                        if (item.hasMenu) entry.openMenu();
                    } else if (event.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else {
                        item.activate();
                    }
                }

                onWheel: event => {
                    wheelAccumulator += event.angleDelta.y;
                    const steps = Math.trunc(wheelAccumulator / 120);
                    if (steps !== 0) {
                        wheelAccumulator -= steps * 120;
                        entry.modelData.scroll(steps, false);
                    }
                }
            }
        }
    }
}
