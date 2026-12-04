// Root of the shell. Run with `qs` (it reads ~/.config/quickshell) or
// `qs -p path/to/dotfiles/quickshell`. Saving any file hot-reloads the shell.
//
// Written against Quickshell 0.3.2. Uses only modules that exist in 0.2.x
// too, except Quickshell.Networking (see services/NetworkService.qml).
//
// Layout of this directory:
//   shell.qml      this file: one wallpaper and one bar per screen
//   Theme.qml      colors (from ../theme/ristretto.json), fonts, sizes
//   Config.qml     user choices (clock format, volume step, ...)
//   Icons.qml      named Nerd Font glyphs
//   Popups.qml     opens a panel on the right screen (pills, IPC)
//   Wallpaper.qml  background layer, replaces hyprpaper
//   services/      one singleton per data source, no UI
//   bar/           the bar and its pieces
//   panels/        the popup panels, ported from Omarchy (MIT): network,
//                  bluetooth, audio, power (battery), monitor, and the
//                  Wi-Fi QR overlay
//   ui/            Omarchy's panel building blocks they need, plus
//                  BarContext.qml standing in for Omarchy's bar object
//   commons/       Omarchy's Style, Color, I18n, ... trimmed (strings.json:
//                  the English strings the panels use)
// Helper scripts the panels run live in ../bin/ (shell-wifi, shell-monitor, ...).

// Lets the per-screen delegates below read `root`.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.ui
import qs.panels.wifiqr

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

    // The Wi-Fi QR code, opened from the network panel. One for all screens:
    // it shows on the focused one.
    WifiQr {
        id: qrOverlay

        Component.onCompleted: BarContext.registerOverlay("wifiqr", qrOverlay)
    }

    // From a terminal or a Hyprland binding:
    //   qs ipc call shell wifi        (also bluetooth, audio, battery, displays: toggle)
    //   qs ipc call shell wifiqr
    //   qs ipc call shell close
    //   qs ipc call shell toggleBar
    //   qs ipc call shell reload
    IpcHandler {
        target: "shell"

        function wifi(): void {
            Popups.toggle("wifi");
        }

        function bluetooth(): void {
            Popups.toggle("bluetooth");
        }

        function audio(): void {
            Popups.toggle("audio");
        }

        function battery(): void {
            Popups.toggle("battery");
        }

        function displays(): void {
            Popups.toggle("displays");
        }

        // The Wi-Fi QR code of the active connection (also a button in the
        // network panel's header).
        function wifiqr(): void {
            Popups.close();
            qrOverlay.open("{}");
        }

        function close(): void {
            Popups.close();
            qrOverlay.close();
        }

        function toggleBar(): void {
            root.barVisible = !root.barVisible;
        }

        function reload(): void {
            Quickshell.reload(false);
        }
    }
}
