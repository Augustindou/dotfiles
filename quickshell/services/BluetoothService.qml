pragma Singleton

// BlueZ, through Quickshell.Bluetooth: adapter on/off, devices, scanning,
// pairing and connecting.

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    readonly property bool available: adapter !== null
    readonly property bool enabled: available && adapter.enabled
    readonly property bool scanning: available && adapter.discovering

    readonly property var devices: Bluetooth.devices.values
    readonly property var connectedDevices: devices.filter(d => d.connected)

    // Paired devices, connected first, then by name.
    readonly property var knownDevices: {
        const list = devices.filter(d => d.paired);
        list.sort((a, b) => {
            if (a.connected !== b.connected) {
                return a.connected ? -1 : 1;
            }
            return name(a).localeCompare(name(b));
        });
        return list;
    }

    // Devices found by a scan that are not paired yet. Nameless ones (only an
    // address) are left out: they are rarely something to pair with.
    readonly property var newDevices: devices.filter(d => !d.paired && d.deviceName !== "")

    // A device just paired from here, to connect it once pairing is done.
    property BluetoothDevice pairing: null

    function name(device) {
        if (device.name !== "") {
            return device.name;
        }
        if (device.deviceName !== "") {
            return device.deviceName;
        }
        return device.address;
    }

    function setEnabled(enabled) {
        if (available) {
            adapter.enabled = enabled;
        }
    }

    function setScanning(scanning) {
        if (available && adapter.discovering !== scanning) {
            adapter.discovering = scanning;
        }
    }

    function toggleConnection(device) {
        if (device.connected) {
            device.disconnect();
        } else {
            device.connect();
        }
    }

    // Pair, trust (so it may reconnect on its own later), then connect.
    function pair(device) {
        device.trusted = true;
        pairing = device;
        device.pair();
    }

    Connections {
        target: root.pairing

        function onPairedChanged() {
            if (root.pairing.paired) {
                root.pairing.connect();
                root.pairing = null;
            }
        }
    }
}
