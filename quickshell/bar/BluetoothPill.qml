// Bluetooth pill: off / on / connected (with the device name, or a count).
// Hidden when the machine has no Bluetooth adapter.
// Click: bluetui (stopgap until the Bluetooth popup exists).

import QtQuick
import Quickshell
import qs
import qs.services

Pill {
    readonly property var connected: BluetoothService.connectedDevices

    visible: BluetoothService.available

    icon: {
        if (!BluetoothService.enabled) {
            return "\u{f00b2}"; // bluetooth-off
        }
        if (connected.length > 0) {
            return "\u{f00b1}"; // bluetooth-connect
        }
        return "\u{f00af}"; // bluetooth
    }
    iconColor: BluetoothService.enabled ? Theme.foreground : Theme.muted
    label: {
        if (connected.length === 1) {
            return connected[0].name;
        }
        if (connected.length > 1) {
            return connected.length + " devices";
        }
        return "";
    }

    onClicked: Quickshell.execDetached(Config.tui("bluetui"))
}
