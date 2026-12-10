// Screen recording and stay awake, left of the clock. Hidden until the pointer
// is over them; one that is on stays visible.
// Also in the launcher (Capture, System); ALT+PRINT records and stops.

import QtQuick
import qs
import qs.services

Row {
    id: root

    spacing: 2

    HoverHandler {
        id: hover
    }

    component Toggle: Pill {
        property bool on: false

        opacity: on ? 1 : hover.hovered ? 0.5 : 0
    }

    Toggle {
        on: RecordingService.recording
        icon: Icons.record
        iconColor: on ? Theme.red : Theme.foreground
        onClicked: Popups.toggleRecording()
    }

    Toggle {
        on: AwakeService.enabled
        icon: Icons.coffee
        onClicked: AwakeService.toggle()
    }
}
