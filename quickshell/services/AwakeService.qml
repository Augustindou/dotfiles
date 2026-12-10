pragma Singleton

// Stay awake: while on, hypridle neither locks nor turns the screens off
// (Wallpaper.qml holds the idle inhibitor). Closing the lid and locking by
// hand work as usual. Off again after a login or a shell restart.

import QtQuick
import Quickshell

Singleton {
    property alias enabled: persisted.enabled

    function toggle() {
        enabled = !enabled;
    }

    // Kept when saving a file hot-reloads the shell.
    PersistentProperties {
        id: persisted
        reloadableId: "stayAwake"
        property bool enabled: false
    }
}
