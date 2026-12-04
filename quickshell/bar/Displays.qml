// Displays pill: only there while more than one display is connected
// (mirrored ones included, so you can always un-mirror from here).
// Click: the displays popup.

import QtQuick
import Quickshell.Hyprland
import qs

Pill {
    id: pill

    visible: Hyprland.monitors.values.length > 1
    icon: Icons.monitor

    onClicked: Popups.toggle("displays", pill)
}
