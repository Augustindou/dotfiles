// Battery pill: level icon and percentage. Hidden when there is no battery.

import QtQuick
import qs
import qs.services

Pill {
    visible: BatteryService.present

    icon: {
        if (BatteryService.charging) {
            return "\u{f0084}"; // battery-charging
        }
        // Index = tens of percent: outline, battery-10 ... battery-90, full.
        const icons = ["\u{f008e}", "\u{f007a}", "\u{f007b}", "\u{f007c}", "\u{f007d}", "\u{f007e}",
                       "\u{f007f}", "\u{f0080}", "\u{f0081}", "\u{f0082}", "\u{f0079}"];
        const tens = Math.round(BatteryService.percent / 10);
        return icons[Math.max(0, Math.min(10, tens))];
    }
    iconColor: {
        if (BatteryService.low) {
            return Theme.red;
        }
        if (BatteryService.charging) {
            return Theme.green;
        }
        return Theme.foreground;
    }
    label: BatteryService.percent + "%"

    // No action yet; a power popup may come later.
}
