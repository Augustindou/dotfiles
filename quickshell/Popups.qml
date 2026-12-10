pragma Singleton

// Opens the popup panels (panels/, ported from Omarchy). Each bar hosts one
// of each panel for its screen; this finds the right one.
//
//   Popups.toggle("wifi", pill)  from a pill click: the panel on that pill's screen
//   Popups.toggle("wifi")        from a key / IPC: the panel on the focused screen
//   Popups.close()
//   Popups.openLauncher()        the launcher's menus (shell.qml opens it)
//   Popups.toggleRecording()     stop recording, or the launcher's Record menu
//
// Names: "wifi", "bluetooth", "audio", "battery", "displays". Only one panel is open at
// a time (ui/BarContext.qml closes the previous one).

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.ui
import qs.services

Singleton {
    id: root

    property var bars: []

    function registerBar(bar) {
        bars = bars.concat([bar]);
    }

    function unregisterBar(bar) {
        bars = bars.filter(b => b !== bar);
    }

    function toggle(name, pill) {
        let screenName = "";
        if (pill && pill.screen) {
            screenName = pill.screen.name;
        } else if (Hyprland.focusedMonitor !== null) {
            screenName = Hyprland.focusedMonitor.name;
        }
        const bar = bars.find(b => b.screen !== null && b.screen.name === screenName) ?? bars[0];
        if (!bar) {
            return;
        }
        const panel = bar.panelFor(name);
        if (panel) {
            panel.toggle();
        }
    }

    function close() {
        BarContext.closeAll();
    }

    signal launcherRequested(string menu)

    function openLauncher() {
        launcherRequested("root");
    }

    // Stops the recording, or asks what to record (the launcher's menu).
    function toggleRecording() {
        if (RecordingService.recording) {
            RecordingService.stop();
        } else {
            launcherRequested("capture.record");
        }
    }
}
