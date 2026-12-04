// The top bar of one screen.
// Left: workspaces. Center: clock. Right: status pills.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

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

    Workspaces {
        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
    }

    Clock {
        anchors.centerIn: parent
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Wifi {}
        BluetoothPill {}
        Volume {}
        Battery {}
    }
}
