// BlueZ, through Quickshell.Bluetooth: adapter on/off and connected devices.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    readonly property bool available: adapter !== null
    readonly property bool enabled: available && adapter.enabled
    readonly property var connectedDevices: Bluetooth.devices.values.filter(d => d.connected)
}
