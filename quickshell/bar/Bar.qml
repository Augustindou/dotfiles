// The top bar of one screen.
// Left: OS logo, workspaces. Center: clock, with toggles on its left. Right: tray icons, then status pills.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.ui
import qs.panels.network
import qs.panels.bluetooth
import qs.panels.audio
import qs.panels.monitor
import qs.panels.power

PanelWindow {
    id: root

    required property ShellScreen modelData

    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    // Windows are placed below the bar (exclusive zone = bar height).
    exclusiveZone: Theme.barHeight
    WlrLayershell.namespace: "shell-bar"
    color: Theme.background

    // The popup panels of this screen (ported from Omarchy, see panels/).
    // Each hangs under its pill. The displays pill only exists with 2+ displays;
    // without it (display key with one screen) that panel hangs under the clock.
    function panelFor(name) {
        if (name === "wifi") return networkPanel;
        if (name === "bluetooth") return bluetoothPanel;
        if (name === "audio") return audioPanel;
        if (name === "displays") return monitorPanel;
        if (name === "battery") return powerPanel;
        return null;
    }

    Component.onCompleted: {
        Popups.registerBar(root);
        for (const panel of [networkPanel, bluetoothPanel, audioPanel, powerPanel, monitorPanel]) {
            BarContext.registerPanel(panel);
        }
    }
    Component.onDestruction: {
        Popups.unregisterBar(root);
        for (const panel of [networkPanel, bluetoothPanel, audioPanel, powerPanel, monitorPanel]) {
            BarContext.unregisterPanel(panel);
        }
    }

    NetworkPanel {
        id: networkPanel
        bar: BarContext
        anchorItem: wifiPill
        screenName: root.screen.name
    }

    BluetoothPanel {
        id: bluetoothPanel
        bar: BarContext
        anchorItem: bluetoothPill
        screenName: root.screen.name
    }

    AudioPanel {
        id: audioPanel
        bar: BarContext
        anchorItem: volumePill
        screenName: root.screen.name
    }

    PowerPanel {
        id: powerPanel
        bar: BarContext
        anchorItem: batteryPill
        screenName: root.screen.name
    }

    MonitorPanel {
        id: monitorPanel
        bar: BarContext
        anchorItem: displaysPill
        screenName: root.screen.name
    }

    OsLogo {
        id: osLogo
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
    }

    Workspaces {
        screen: root.screen
        anchors.left: osLogo.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
    }

    Clock {
        id: clock
        anchors.centerIn: parent
    }

    Toggles {
        anchors.right: clock.left
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Tray {
            anchors.verticalCenter: parent.verticalCenter
            screenName: root.screen.name
        }
        Volume {
            id: volumePill
        }
        BluetoothPill {
            id: bluetoothPill
        }
        Wifi {
            id: wifiPill
        }
        Displays {
            id: displaysPill
        }
        Battery {
            id: batteryPill
        }
    }
}
