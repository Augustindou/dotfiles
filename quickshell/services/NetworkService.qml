// NetworkManager, through Quickshell.Networking: is there a link, and what kind.
//
// Quickshell.Networking is the newest module used here (0.3.x). If the NixOS
// Quickshell lacks it, replace this file's body with a Process polling
// `nmcli -t -f TYPE,STATE,CONNECTION device` and keep the same properties.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired) ?? null

    // The Wi-Fi network we are connected to, or null.
    readonly property var wifiNetwork: {
        if (wifiDevice === null) {
            return null;
        }
        return wifiDevice.networks.values.find(n => n.connected) ?? null;
    }

    readonly property bool wifiEnabled: Networking.wifiEnabled

    // "ethernet", "wifi" or "none". Wired wins when both are up.
    readonly property string kind: {
        if (wiredDevice !== null && wiredDevice.connected) {
            return "ethernet";
        }
        if (wifiNetwork !== null || (wifiDevice !== null && wifiDevice.connected)) {
            return "wifi";
        }
        return "none";
    }

    readonly property string ssid: wifiNetwork !== null ? wifiNetwork.name : ""
    readonly property int signal: wifiNetwork !== null ? Math.round(wifiNetwork.signalStrength * 100) : 0 // 0..100
}
