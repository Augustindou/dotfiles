// A status pill: an icon, an optional label, and mouse input.
// The pills (Wifi, Volume, ...) set icon/label and handle the signals.
//
// Usage:
//   Pill {
//       icon: "\u{f057e}"
//       label: "42%"
//       onClicked: ...
//       onRightClicked: ...
//       onScrolled: steps => ...   // +1 per notch up, -1 per notch down
//   }

import QtQuick
import qs

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.foreground
    property int maxLabelWidth: 0 // 0 = no limit; longer labels end in "…"

    signal clicked
    signal rightClicked
    signal scrolled(int steps)

    implicitWidth: content.implicitWidth + 2 * Theme.padding
    implicitHeight: Theme.pillHeight
    radius: Theme.radius
    color: mouse.containsMouse ? Theme.selection : "transparent"

    Row {
        id: content

        anchors.centerIn: parent
        spacing: Theme.spacing

        BarText {
            text: root.icon
            color: root.iconColor
            font.pixelSize: Theme.iconSize
            anchors.verticalCenter: parent.verticalCenter
        }

        BarText {
            text: root.label
            visible: root.label !== ""
            width: root.maxLabelWidth > 0 ? Math.min(implicitWidth, root.maxLabelWidth) : implicitWidth
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse

        // Touchpads send many small deltas; add them up until they make a
        // full notch (120) so one notch = one step on every device.
        property int wheelAccumulator: 0

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onClicked: mouseEvent => {
            if (mouseEvent.button === Qt.RightButton) {
                root.rightClicked();
            } else {
                root.clicked();
            }
        }

        onWheel: wheelEvent => {
            wheelAccumulator += wheelEvent.angleDelta.y;
            const steps = Math.trunc(wheelAccumulator / 120);
            if (steps !== 0) {
                wheelAccumulator -= steps * 120;
                root.scrolled(steps);
            }
        }
    }
}
