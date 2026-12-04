// Battery pill: "93% [icon]". Orange below 20%, red below 10%.
// Hidden when there is no battery. Click: the battery panel (panels/power).

import QtQuick
import qs
import qs.services

Pill {
    id: pill

    readonly property color levelColor: {
        if (BatteryService.percent < 10) {
            return Theme.red;
        }
        if (BatteryService.percent < 20) {
            return Theme.orange;
        }
        return Theme.foreground;
    }

    visible: BatteryService.present

    labelFirst: true
    label: BatteryService.percent + "%"
    labelColor: levelColor
    icon: Icons.battery(BatteryService.percent, BatteryService.charging)
    iconColor: levelColor

    onClicked: Popups.toggle("battery", pill)  // panels/power
}
