// Text with the bar's font and color, so components don't repeat them.

import QtQuick
import qs

Text {
    color: Theme.foreground
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    verticalAlignment: Text.AlignVCenter
}
