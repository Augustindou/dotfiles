// The wallpaper, drawn on the background layer of one screen.
// Replaces hyprpaper: nothing else needs to run for a wallpaper.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

PanelWindow {
    id: root

    required property ShellScreen modelData

    screen: modelData

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore // cover the whole screen, bar included
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "shell-wallpaper"

    color: Theme.darkerBackground // shown while the image loads, or if it is missing

    // Stay awake. Here because this window is always there, unlike the bar.
    IdleInhibitor {
        window: root
        enabled: AwakeService.enabled
    }

    Image {
        anchors.fill: parent
        source: "file://" + Quickshell.shellPath("../theme/wallpapers/1-color-curves.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // Decode at screen size, not at the file's full size.
        sourceSize.width: root.width
        sourceSize.height: root.height
    }
}
