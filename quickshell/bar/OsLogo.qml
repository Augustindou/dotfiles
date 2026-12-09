// The OS logo (Arch or NixOS, from /etc/os-release), left of the workspaces.
// Click: the launcher with its menus.

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Rectangle {
    id: root

    // ID and ID_LIKE: Omarchy says ID=omarchy, ID_LIKE=arch.
    readonly property var osIds: {
        const text = osRelease.text();
        const ids = [];
        for (const key of ["ID", "ID_LIKE"]) {
            const match = new RegExp("^" + key + "=[\"']?([^\"'\\n]+)", "m").exec(text);
            if (match) ids.push(...match[1].split(" "));
        }
        return ids;
    }

    implicitWidth: Theme.iconSize + 2 * Theme.padding
    implicitHeight: Theme.pillHeight
    radius: Theme.radius
    color: mouse.containsMouse ? Theme.selection : "transparent"

    FileView {
        id: osRelease
        path: "/etc/os-release"
        blockLoading: true
    }

    BarText {
        anchors.centerIn: parent
        font.pixelSize: Theme.iconSize
        // Nerd Font: nf-linux-nixos, nf-linux-archlinux, else Tux.
        text: root.osIds.includes("nixos") ? "\uf313" : root.osIds.includes("arch") ? "\uf303" : "\uf31a"
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Popups.openLauncher()
    }
}
