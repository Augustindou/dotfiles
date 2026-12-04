// Root of the shell. Run with `qs` (it reads ~/.config/quickshell) or
// `qs -p path/to/dotfiles/quickshell`. Saving any file hot-reloads the shell.
//
// Written against Quickshell 0.3.2. Uses only modules that exist in 0.2.x
// too, except Quickshell.Networking (see services/NetworkService.qml).
//
// Layout of this directory:
//   shell.qml      this file: one wallpaper and one bar per screen
//   Theme.qml      colors (from ../theme/ristretto.json), fonts, sizes
//   Config.qml     user choices (clock format, terminal for TUIs, ...)
//   Wallpaper.qml  background layer, replaces hyprpaper
//   services/      one singleton per data source, no UI
//   bar/           the bar and its pieces

// Lets the per-screen delegates below read `root`.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar

ShellRoot {
    id: root

    property bool barVisible: true

    Variants {
        model: Quickshell.screens

        Wallpaper {}
    }

    Variants {
        model: Quickshell.screens

        Bar {
            visible: root.barVisible
        }
    }

    // From a terminal or a Hyprland binding:
    //   qs ipc call shell toggleBar
    //   qs ipc call shell reload
    IpcHandler {
        target: "shell"

        function toggleBar(): void {
            root.barVisible = !root.barVisible;
        }

        function reload(): void {
            Quickshell.reload(false);
        }
    }
}
