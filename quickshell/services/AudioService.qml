// PipeWire: volume and mute of the default output, mute of the default input.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    // A node's volume and mute are only filled in while it is tracked.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(node => node !== null)
    }

    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0 // 0..1
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property bool micMuted: source !== null && source.audio !== null ? source.audio.muted : false

    function setVolume(value) {
        if (!ready) {
            return;
        }
        sink.audio.volume = Math.max(0, Math.min(Config.volumeMax, value));
    }

    function changeVolume(delta) {
        setVolume(volume + delta);
    }

    function toggleMute() {
        if (ready) {
            sink.audio.muted = !sink.audio.muted;
        }
    }

    function toggleMicMute() {
        if (source !== null && source.audio !== null) {
            source.audio.muted = !source.audio.muted;
        }
    }
}
