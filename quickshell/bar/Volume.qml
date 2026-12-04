// Volume pill: output volume. Scroll to change, click to mute,
// right-click: wiremix (stopgap until the audio popup exists).

import QtQuick
import Quickshell
import qs
import qs.services

Pill {
    readonly property int percent: Math.round(AudioService.volume * 100)

    visible: AudioService.ready

    icon: {
        if (AudioService.muted) {
            return "\u{f0581}"; // volume-off
        }
        if (percent >= 60) {
            return "\u{f057e}"; // volume-high
        }
        if (percent >= 25) {
            return "\u{f0580}"; // volume-medium
        }
        return "\u{f057f}"; // volume-low
    }
    iconColor: AudioService.muted ? Theme.muted : Theme.foreground
    label: percent + "%"

    onClicked: AudioService.toggleMute()
    onRightClicked: Quickshell.execDetached(Config.tui("wiremix"))
    onScrolled: steps => AudioService.changeVolume(steps * Config.volumeStep)
}
