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
//   launcher/      the launcher, clipboard history and emoji picker, ported
//                  from Omarchy's menu, clipboard and emojis plugins
//   osd/           volume / brightness popup, notifications/ (replaces
//                  mako), lock/ (replaces hyprlock): ported from Omarchy
// Helper scripts the panels run live in ../bin/ (shell-wifi, shell-monitor, ...).

// Lets the per-screen delegates below read `root`.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.ui
import qs.panels.wifiqr
import qs.launcher
import qs.osd
import qs.notifications
import qs.lock
import qs.services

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

    // The launcher, clipboard history and emoji picker (launcher/). One of
    // each; they show on the focused screen.
    Launcher {
        id: launcherWindow

        onShellAction: name => root.openShellWindow(name)
    }

    Clipboard {
        id: clipboardWindow
    }

    Emojis {
        id: emojiWindow
    }

    // Volume / brightness popup: reacts to the changes by itself.
    Osd {}

    // The notification daemon and its toasts.
    Service {
        id: notifications
    }

    // The lock screen. Only through lock() below.
    Lock {
        id: lockScreen
    }

    // "shell:<name>" actions from the launcher's menu.
    function openShellWindow(name) {
        if (name === "clipboard") {
            clipboardWindow.open("{}");
        } else if (name === "emojis") {
            emojiWindow.open("{}");
        } else if (name === "awake") {
            AwakeService.toggle();
        } else if (name === "record") {
            RecordingService.start([]);
        } else if (name === "record-audio") {
            RecordingService.start(["--desktop-audio"]);
        } else if (name === "record-mic") {
            RecordingService.start(["--desktop-audio", "--microphone"]);
        } else if (name === "record-camera") {
            RecordingService.start(["--desktop-audio", "--microphone", "--camera"]);
        } else if (name === "record-stop") {
            RecordingService.stop();
        } else {
            Popups.toggle(name);
        }
    }

    // Only one of the launcher, clipboard and emoji picker at a time.
    function closePickers() {
        launcherWindow.close();
        clipboardWindow.close();
        emojiWindow.close();
    }

    // From a terminal or a Hyprland binding:
    //   qs ipc call shell wifi        (also bluetooth, audio, battery, displays: toggle)
    //   qs ipc call shell wifiqr
    //   qs ipc call shell launcher    (also clipboard, emojis: toggle)
    //   qs ipc call shell close
    //   qs ipc call shell dismissNotification   (also dismissAllNotifications,
    //                                            notificationHistory, toggleDnd)
    //   qs ipc call shell record      (stop recording, or the Record menu)
    //   qs ipc call shell toggleAwake
    //   qs ipc call shell lock
    //   qs ipc call shell toggleBar
    //   qs ipc call shell reload
    // The OS logo and the record button in the bar.
    Connections {
        target: Popups
        function onLauncherRequested(menu) {
            ipc.menu(menu);
        }
    }

    IpcHandler {
        id: ipc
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

        function launcher(): void {
            const wasOpen = launcherWindow.opened;
            root.closePickers();
            if (!wasOpen) {
                Popups.close();
                launcherWindow.open("root");
            }
        }

        // The launcher opened on one of its submenus, e.g. `menu system`.
        function menu(name: string): void {
            const wasOpen = launcherWindow.opened;
            root.closePickers();
            if (!wasOpen) {
                Popups.close();
                launcherWindow.open(name);
            }
        }

        function clipboard(): void {
            const wasOpen = clipboardWindow.opened;
            root.closePickers();
            if (!wasOpen) {
                Popups.close();
                clipboardWindow.open("{}");
            }
        }

        function emojis(): void {
            const wasOpen = emojiWindow.opened;
            root.closePickers();
            if (!wasOpen) {
                Popups.close();
                emojiWindow.open("{}");
            }
        }

        function close(): void {
            Popups.close();
            qrOverlay.close();
            root.closePickers();
        }

        // The newest toast.
        function dismissNotification(): void {
            notifications.dismissNewest();
        }

        function dismissAllNotifications(): void {
            notifications.clearAll();
        }

        // The last few closed notifications, shown again.
        function notificationHistory(): void {
            notifications.replayHistory();
        }

        // Do Not Disturb: toasts go straight to history (critical ones still
        // show). Returns "on" or "off".
        function toggleDnd(): string {
            notifications.doNotDisturb = !notifications.doNotDisturb;
            return notifications.doNotDisturb ? "on" : "off";
        }

        function record(): void {
            Popups.toggleRecording();
        }

        // From bin/shell-screenrecord, when a recording starts or ends.
        function refreshRecording(): void {
            RecordingService.refresh();
        }

        // Stay awake: no automatic lock or screen off. Returns "on" or "off".
        function toggleAwake(): string {
            AwakeService.toggle();
            return AwakeService.enabled ? "on" : "off";
        }

        // hypridle's lock_cmd and SUPER+CTRL+L. Returns "ok", "locked"
        // (already) or "missing-pam" (no /etc/pam.d/quickshell: refuses).
        function lock(): string {
            return lockScreen.lock();
        }

        function toggleBar(): void {
            root.barVisible = !root.barVisible;
        }

        function reload(): void {
            Quickshell.reload(false);
        }
    }
}
