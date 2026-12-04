// Network pill: Wi-Fi strength and name, or wired, or disconnected.
// Click: nmtui (stopgap until the Wi-Fi popup exists).

import QtQuick
import Quickshell
import qs
import qs.services

Pill {
    icon: {
        if (NetworkService.kind === "ethernet") {
            return "\u{f0200}"; // ethernet
        }
        if (NetworkService.kind === "wifi") {
            const signal = NetworkService.signal;
            if (signal >= 75) return "\u{f0928}"; // wifi-strength-4
            if (signal >= 50) return "\u{f0925}"; // wifi-strength-3
            if (signal >= 25) return "\u{f0922}"; // wifi-strength-2
            return "\u{f091f}"; // wifi-strength-1
        }
        return "\u{f092e}"; // wifi-strength-off-outline: no network
    }
    iconColor: NetworkService.kind === "none" ? Theme.muted : Theme.foreground
    label: NetworkService.ssid

    onClicked: Quickshell.execDetached(Config.tui("nmtui"))
}
