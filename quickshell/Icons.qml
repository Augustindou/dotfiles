pragma Singleton

// Nerd Font glyphs (Material Design range), named, so components don't carry
// raw codepoints around. Look glyphs up at https://www.nerdfonts.com/cheat-sheet

import QtQuick
import Quickshell

Singleton {
    readonly property string ethernet: "\u{f0200}"
    readonly property string wifiOff: "\u{f092e}" // wifi-strength-off-outline
    readonly property string lock: "\u{f033e}"
    readonly property string check: "\u{f012c}"

    readonly property string bluetooth: "\u{f00af}"
    readonly property string bluetoothOff: "\u{f00b2}"
    readonly property string bluetoothConnected: "\u{f00b1}"
    readonly property string search: "\u{f0349}" // magnify

    readonly property string speaker: "\u{f04c3}"
    readonly property string mic: "\u{f036c}"
    readonly property string micOff: "\u{f036d}"

    readonly property string monitor: "\u{f0379}"
    readonly property string laptop: "\u{f0322}"

    readonly property string record: "\u{f0ec2}" // record-circle
    readonly property string coffee: "\u{f0176}"

    readonly property string workspaceShown: "\u{f14fb}"

    // Wi-Fi signal, percent 0..100.
    function wifi(percent) {
        if (percent >= 75) return "\u{f0928}"; // wifi-strength-4
        if (percent >= 50) return "\u{f0925}"; // wifi-strength-3
        if (percent >= 25) return "\u{f0922}"; // wifi-strength-2
        return "\u{f091f}"; // wifi-strength-1
    }

    // Output volume, percent 0..100.
    function volume(percent, muted) {
        if (muted || percent <= 0) return "\u{f0581}"; // volume-off
        if (percent >= 60) return "\u{f057e}"; // volume-high
        if (percent >= 25) return "\u{f0580}"; // volume-medium
        return "\u{f057f}"; // volume-low
    }

    // Battery, percent 0..100.
    function battery(percent, charging) {
        if (charging) {
            return "\u{f0084}"; // battery-charging
        }
        // Index = tens of percent: outline, battery-10 ... battery-90, full.
        const icons = ["\u{f008e}", "\u{f007a}", "\u{f007b}", "\u{f007c}", "\u{f007d}", "\u{f007e}",
                       "\u{f007f}", "\u{f0080}", "\u{f0081}", "\u{f0082}", "\u{f0079}"];
        const tens = Math.round(percent / 10);
        return icons[Math.max(0, Math.min(10, tens))];
    }
}
