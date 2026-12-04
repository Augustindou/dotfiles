// Volume pill, icon only. Scroll to change, click: the audio popup,
// right-click to mute.

import QtQuick
import qs
import qs.services

Pill {
    id: pill

    visible: AudioService.ready

    icon: Icons.volume(Math.round(AudioService.volume * 100), AudioService.muted)
    iconColor: AudioService.muted ? Theme.muted : Theme.foreground

    onClicked: Popups.toggle("audio", pill)
    onRightClicked: AudioService.toggleMute()
    onScrolled: steps => AudioService.changeVolume(steps * Config.volumeStep)
}
