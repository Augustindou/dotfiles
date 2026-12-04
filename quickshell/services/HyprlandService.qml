// Hyprland workspaces, as the bar wants them.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Singleton {
    id: root

    // Workspaces 1..Config.workspaceCount that have windows or are shown on a
    // monitor, sorted by number. Empty, hidden ones are left out.
    readonly property var workspaces: {
        const result = [];
        for (const workspace of Hyprland.workspaces.values) {
            if (workspace.id < 1 || workspace.id > Config.workspaceCount) {
                continue;
            }
            const occupied = workspace.toplevels.values.length > 0;
            if (occupied || workspace.active || workspace.focused) {
                result.push(workspace);
            }
        }
        result.sort((a, b) => a.id - b.id);
        return result;
    }

    // Only for workspaces that exist (everything in `workspaces` does).
    function focus(workspace) {
        workspace.activate();
    }
}
