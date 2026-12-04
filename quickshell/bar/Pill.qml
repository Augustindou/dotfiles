// A status pill: an icon, an optional label, and mouse input.
// The pills (Wifi, Volume, ...) set icon/label and handle the signals.
//
// Usage:
//   Pill {
//       id: pill
//       icon: Icons.speaker
//       label: "42%"
//       onClicked: Popups.toggle("audio", pill)   // opens panels/audio
//       onRightClicked: ...
//       onScrolled: steps => ...   // +1 per notch up, -1 per notch down
//   }

import QtQuick
import Quickshell
import qs
import qs.ui

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.foreground
    property color labelColor: Theme.foreground
    property bool labelFirst: false // "93% [icon]" instead of "[icon] 93%"
    property int maxLabelWidth: 0 // 0 = no limit; longer labels end in "…"

    // The bar window and screen this pill is on; popups opened from it
    // appear there.
    readonly property var barWindow: QsWindow.window
    readonly property ShellScreen screen: barWindow ? barWindow.screen : null

    // An open panel covers the bar and forwards clicks on it here.
    function triggerPress(button) {
        if (button === Qt.RightButton) {
            rightClicked();
        } else {
            clicked();
        }
    }

    Component.onCompleted: BarContext.registerClickTarget(root)
    Component.onDestruction: BarContext.unregisterClickTarget(root)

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
        layoutDirection: root.labelFirst ? Qt.RightToLeft : Qt.LeftToRight

        BarText {
            text: root.icon
            color: root.iconColor
            font.pixelSize: Theme.iconSize
            anchors.verticalCenter: parent.verticalCenter
        }

        BarText {
            text: root.label
            color: root.labelColor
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

        onClicked: mouseEvent => root.triggerPress(mouseEvent.button)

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
