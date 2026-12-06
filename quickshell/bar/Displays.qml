// Displays pill, always shown. Click: the displays popup.

import QtQuick
import qs

Pill {
    id: pill

    icon: Icons.monitor

    onClicked: Popups.toggle("displays", pill)
}
