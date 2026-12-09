// The system tray: every app's tray icon, always shown, no overflow, drawn in
// the bar's text colour (shaders/mono.frag).
// Left or right click: the app's menu (TrayMenu), or its own action if it
// has no menu. Middle click and scroll: passed to the app.

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs
import qs.ui

Row {
    id: root

    spacing: 2

    // The bar's screen name, for the menu (one per bar).
    required property string screenName

    TrayMenu {
        id: menu
        bar: BarContext
        screenName: root.screenName
        fallbackAnchor: root
    }

    Repeater {
        model: SystemTray.items

        Rectangle {
            id: entry

            required property SystemTrayItem modelData

            readonly property bool symbolic: String(modelData.icon).indexOf("-symbolic") >= 0
            readonly property var barWindow: QsWindow.window

            // Left or right click: the menu, or the app's own action.
            function press() {
                if (modelData.hasMenu) {
                    menu.toggleFor(entry, modelData);
                } else {
                    menu.close();
                    modelData.activate();
                }
            }

            // An open panel covers the bar and forwards clicks on it here.
            function triggerPress(button) {
                if (button === Qt.MiddleButton) modelData.secondaryActivate();
                else press();
            }

            Component.onCompleted: BarContext.registerClickTarget(entry)
            Component.onDestruction: BarContext.unregisterClickTarget(entry)

            // Same width as a pill with only an icon.
            implicitWidth: Theme.iconSize + 2 * Theme.padding
            implicitHeight: Theme.pillHeight
            radius: Theme.radius
            color: mouse.containsMouse || (menu.opened && menu.openFor === entry) ? Theme.selection : "transparent"

            Image {
                id: icon
                anchors.centerIn: parent
                width: Theme.iconSize
                height: Theme.iconSize
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                fillMode: Image.PreserveAspectFit
                source: entry.modelData.icon
                visible: false
            }

            ShaderEffect {
                anchors.fill: icon
                property var source: icon
                property color color: Theme.foreground
                property real silhouette: entry.symbolic ? 1 : 0
                fragmentShader: Qt.resolvedUrl("shaders/mono.frag.qsb")
            }

            MouseArea {
                id: mouse

                property int wheelAccumulator: 0

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                onClicked: event => entry.triggerPress(event.button)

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
