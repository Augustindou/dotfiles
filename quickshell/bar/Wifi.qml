// Network pill, icon only: Wi-Fi strength, wired, or no network.
// Click: the Wi-Fi popup.

import QtQuick
import qs
import qs.services

Pill {
    id: pill

    icon: {
        if (NetworkService.kind === "ethernet") {
            return Icons.ethernet;
        }
        if (NetworkService.kind === "wifi") {
            return Icons.wifi(NetworkService.signal);
        }
        return Icons.wifiOff;
    }
    iconColor: NetworkService.kind === "none" ? Theme.muted : Theme.foreground

    onClicked: Popups.toggle("wifi", pill)
}
