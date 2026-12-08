// The system tray: every app's tray icon, always shown, no overflow, drawn in
// the bar's text colour (shaders/mono.frag).
// Left click: focus the app's window if it has one, else the app's own
// action (or its menu, if a menu is all it has). Right click: its menu
// (TrayMenu). Middle click and scroll: passed to the app.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs

Row {
    id: root

    spacing: 2

    // The open window of a tray app: its class matches the item's title or
    // id ("spotify" / "spotify-client" for class Spotify).
    function windowAddress(item) {
        const names = [String(item.title || ""), String(item.id || "")].map(n => n.toLowerCase()).filter(n => n);
        const list = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        for (const toplevel of list) {
            const ipc = toplevel.lastIpcObject;
            const cls = String((ipc && ipc.class) || "").toLowerCase();
            if (!cls) continue;
            for (const name of names) {
                if (cls === name || name.startsWith(cls + "-") || cls.startsWith(name + "-"))
                    return String(ipc.address || "");
            }
        }
        return "";
    }

    TrayMenu {
        id: menu
    }

    Repeater {
        model: SystemTray.items

        Rectangle {
            id: entry

            required property SystemTrayItem modelData

            readonly property bool symbolic: String(modelData.icon).indexOf("-symbolic") >= 0

            // Same width as a pill with only an icon.
            implicitWidth: Theme.iconSize + 2 * Theme.padding
            implicitHeight: Theme.pillHeight
            radius: Theme.radius
            color: mouse.containsMouse || menu.openFor === entry ? Theme.selection : "transparent"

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

                onClicked: event => {
                    const item = entry.modelData;
                    if (event.button === Qt.RightButton || (item.onlyMenu && item.hasMenu)) {
                        if (item.hasMenu) menu.toggle(entry, item);
                    } else if (event.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else {
                        menu.close();
                        const address = root.windowAddress(item);
                        if (/^0x[0-9a-f]+$/i.test(address))
                            Hyprland.dispatch('hl.dsp.focus({window = hl.get_window("address:' + address + '")})');
                        else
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
