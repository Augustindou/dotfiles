pragma Singleton

// Hyprland workspaces, as the bar wants them.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Singleton {
    id: root

    // Workspace numbers the bar shows: 1-5 always, plus any other workspace
    // up to Config.workspaceCount that exists (has windows or is on screen).
    readonly property var workspaceIds: {
        const ids = [1, 2, 3, 4, 5];
        for (const workspace of Hyprland.workspaces.values) {
            const id = workspace.id;
            if (id >= 1 && id <= Config.workspaceCount && !ids.includes(id)) {
                ids.push(id);
            }
        }
        ids.sort((a, b) => a - b);
        return ids;
    }

    // The HyprlandWorkspace with this number, or null if it doesn't exist.
    function workspace(id) {
        for (const workspace of Hyprland.workspaces.values) {
            if (workspace.id === id) {
                return workspace;
            }
        }
        return null;
    }

    function occupied(id) {
        const workspace = root.workspace(id);
        return workspace !== null && workspace.toplevels.values.length > 0;
    }

    function focus(id) {
        const workspace = root.workspace(id);
        if (workspace !== null) {
            workspace.activate();
            return;
        }
        // An empty workspace doesn't exist yet; ask Hyprland to create it.
        if (Hyprland.usingLua) {
            Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })");
        } else {
            Hyprland.dispatch("workspace " + id);
        }
    }
}
