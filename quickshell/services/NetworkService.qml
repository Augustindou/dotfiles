pragma Singleton

// NetworkManager, through Quickshell.Networking: link state, Wi-Fi networks,
// connecting and forgetting.
//
// Quickshell.Networking is the newest module used here (0.3.x). If the NixOS
// Quickshell lacks it, this file is the one to rewrite (with nmcli).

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

    // Wi-Fi networks in range (and saved ones), connected first, then by signal.
    readonly property var networks: {
        if (wifiDevice === null) {
            return [];
        }
        const list = wifiDevice.networks.values.filter(n => n.name !== "");
        list.sort((a, b) => {
            if (a.connected !== b.connected) {
                return a.connected ? -1 : 1;
            }
            return b.signalStrength - a.signalStrength;
        });
        return list;
    }

    readonly property bool wifiAvailable: wifiDevice !== null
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
    readonly property int signal: wifiNetwork !== null ? percent(wifiNetwork) : 0 // 0..100

    function percent(network) {
        return Math.round(network.signalStrength * 100);
    }

    function isSecured(network) {
        return network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe;
    }

    function setWifiEnabled(enabled) {
        Networking.wifiEnabled = enabled;
    }

    // Scan for networks while something (the Wi-Fi popup) shows the list.
    function setScanning(scanning) {
        if (wifiDevice !== null) {
            wifiDevice.scannerEnabled = scanning;
        }
    }
}
