// The clock, in the one format set in Config.clockFormat. Not clickable.

import QtQuick
import Quickshell
import qs

BarText {
    // Tick every second only if the format shows seconds.
    SystemClock {
        id: clock
        precision: Config.clockFormat.includes("s") ? SystemClock.Seconds : SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, Config.clockFormat)
}
