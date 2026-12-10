// Volume pill, icon only. Scroll to change, click: the audio popup,
// right-click to mute.

import QtQuick
import qs
import qs.services

Pill {
    id: pill

    visible: AudioService.ready

    readonly property int percent: Math.round(AudioService.volume * 100)

    // 0% looks the same as muted.
    icon: Icons.volume(percent, AudioService.muted)
    iconColor: AudioService.muted || percent <= 0 ? Theme.muted : Theme.foreground

    onClicked: Popups.toggle("audio", pill)
    onRightClicked: AudioService.toggleMute()
    onScrolled: steps => AudioService.changeVolume(steps * Config.volumeStep)
}
