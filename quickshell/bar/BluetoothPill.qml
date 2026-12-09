// Bluetooth pill: off / on / connected, as an icon only.
// Hidden when the machine has no Bluetooth adapter.
// Click: the Bluetooth popup.

import QtQuick
import qs
import qs.services

Pill {
    id: pill

    readonly property var connected: BluetoothService.connectedDevices

    visible: BluetoothService.available

    icon: {
        if (!BluetoothService.enabled) {
            return Icons.bluetoothOff;
        }
        if (connected.length > 0) {
            return Icons.bluetoothConnected;
        }
        return Icons.bluetooth;
    }
    iconColor: BluetoothService.enabled ? Theme.foreground : Theme.muted

    onClicked: Popups.toggle("bluetooth", pill)
}
