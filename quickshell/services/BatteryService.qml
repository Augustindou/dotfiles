// UPower: the laptop battery. `present` is false on the desktop.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    // UPower's combined view of all batteries.
    readonly property UPowerDevice device: UPower.displayDevice

    readonly property bool present: device !== null && device.ready && device.isPresent && device.isLaptopBattery
    readonly property int percent: present ? Math.round(device.percentage * 100) : 0 // percentage is 0..1
    readonly property bool charging: present && device.state === UPowerDeviceState.Charging
    readonly property bool full: present && device.state === UPowerDeviceState.FullyCharged
    readonly property bool low: present && !charging && percent <= 15
}
