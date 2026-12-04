pragma Singleton

// Colors, fonts and sizes. Everything visual reads from here.
//
// The palette comes from ../theme/ristretto.json (the same file the rest of the
// dotfiles use). It is watched: editing the JSON recolors the shell live.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // The parsed JSON. Read colors through the properties below, not this.
    property var palette: ({})

    FileView {
        path: Quickshell.shellPath("../theme/ristretto.json")
        blockLoading: true // so the first frame already has the right colors
        watchChanges: true

        onFileChanged: reload()

        onLoaded: {
            try {
                root.palette = JSON.parse(text());
            } catch (error) {
                console.warn("Theme: cannot parse ristretto.json:", error);
            }
        }

        onLoadFailed: error => console.warn("Theme: cannot read ristretto.json:", FileViewError.toString(error))
    }

    // A missing key shows up as loud magenta instead of failing silently.
    function pick(key) {
        const value = palette[key];
        if (value === undefined) {
            return "#ff00ff";
        }
        return value;
    }

    // Colors
    readonly property color accent: pick("accent")
    readonly property color background: pick("background")
    readonly property color darkBackground: pick("dark_background")
    readonly property color darkerBackground: pick("darker_background")
    readonly property color lighterBackground: pick("lighter_background")
    readonly property color foreground: pick("foreground")
    readonly property color muted: pick("muted")
    readonly property color selection: pick("selection")
    readonly property color red: pick("red")
    readonly property color yellow: pick("yellow")
    readonly property color orange: pick("orange")
    readonly property color green: pick("green")
    readonly property color cyan: pick("cyan")
    readonly property color magenta: pick("magenta")

    // Fonts (the Nerd Font has the icons too)
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 13
    readonly property int iconSize: 15

    // Sizes
    readonly property int barHeight: 30
    readonly property int pillHeight: 22
    readonly property int spacing: 6
    readonly property int padding: 10
    readonly property int radius: 8 // same as the Hyprland window rounding

    // Popups
    readonly property int popupWidth: 340 // content width, without padding
    readonly property int rowHeight: 32
    readonly property int smallFontSize: 11
}
