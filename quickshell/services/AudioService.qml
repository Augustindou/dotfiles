pragma Singleton

// PipeWire: output and input devices, the default ones, volume and mute.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    // Hardware outputs and inputs (no per-app streams).
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.audio !== null && n.isSink && !n.isStream)
    readonly property var inputs: Pipewire.nodes.values.filter(n => n.audio !== null && !n.isSink && !n.isStream)

    // A node's volume and mute are only filled in while it is tracked.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(node => node !== null)
    }

    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0 // 0..1
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property bool micReady: source !== null && source.audio !== null
    readonly property bool micMuted: micReady ? source.audio.muted : false

    function name(node) {
        if (node.description !== "") {
            return node.description;
        }
        if (node.nickname !== "") {
            return node.nickname;
        }
        return node.name;
    }

    function setDefaultOutput(node) {
        Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultInput(node) {
        Pipewire.preferredDefaultAudioSource = node;
    }

    function setVolume(value) {
        if (!ready) {
            return;
        }
        sink.audio.volume = Math.max(0, Math.min(Config.volumeMax, value));
        sink.audio.muted = false; // changing the volume unmutes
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
        if (micReady) {
            source.audio.muted = !source.audio.muted;
        }
    }
}
