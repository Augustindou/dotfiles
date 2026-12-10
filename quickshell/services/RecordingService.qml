pragma Singleton

// Screen recording, through ../bin/shell-screenrecord. The script runs on its
// own, so a recording survives a shell restart; it calls refresh() (IPC
// refreshRecording) when a recording starts or ends.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("../bin/shell-screenrecord")
    property bool recording: false

    // options: "--desktop-audio", "--microphone", "--camera"
    function start(options) {
        Quickshell.execDetached([script, "start"].concat(options));
    }

    function stop() {
        Quickshell.execDetached([script, "stop"]);
    }

    function refresh() {
        status.running = true;
    }

    Process {
        id: status
        command: [root.script, "status"]
        running: true
        onExited: exitCode => root.recording = exitCode === 0
    }
}
