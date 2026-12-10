// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/notifications/Toast.qml
// One notification card: icon, title, age / close mark, body. Left click
// activates it, any other button dismisses it, hovering holds its timer and
// opens the body. The sender's actions (Open, Edit...) are buttons under it.
// Dropped: deck placement, codes, glyph
// hints, symbolic-icon tinting, right-to-left mirroring.

import QtQuick
import Quickshell
import qs
import qs.commons
import qs.commons as Commons
import qs.ui

import "Security.js" as Security

Item {
  id: card

  property var row: ({})
  property double now: Date.now()

  signal expired()
  signal activated()
  signal dismissed()
  signal actionPicked(string identifier)

  readonly property bool hovered: hover.hovered
  readonly property bool critical: row.urgency === 2
  readonly property color textColor: Commons.Color.popups.text
  readonly property color dimColor: Qt.darker(textColor, 1.4)
  readonly property color bodyColor: Qt.darker(textColor, 1.15)
  readonly property color accentColor: critical ? Commons.Color.urgent
                                               : (row.urgency === 0 ? dimColor : Commons.Color.accent)
  readonly property bool hasBody: String(row.body || "").length > 0
  readonly property var buttons: {
    try { return row.actions ? JSON.parse(row.actions) : [] } catch (e) { return [] }
  }
  readonly property real contentPadding: Style.space(10)
  readonly property int fade: Style.duration(150)

  // Nothing while it is fresh, then minutes, then the clock time, then the day.
  function ago() {
    var t = Number(row.ts || 0) * 1000
    if (!t) return ""
    var s = Math.max(0, (now - t) / 1000)
    if (s < 300) return ""
    if (s < 3600) return Math.round(s / 60) + "m"
    var then = new Date(t)
    if (new Date(now).toDateString() === then.toDateString()) return Qt.formatTime(then, "HH:mm")
    return Qt.formatDate(then, "ddd")
  }
  readonly property string ageText: ago()

  // Pausing holds the remaining time rather than restarting it. An update
  // (replaces_id) gets a fresh display period.
  property real remaining: Number(row.duration || 0)
  readonly property string arrival: String(row.ts) + ":" + String(row.duration)
  onArrivalChanged: remaining = Number(row.duration || 0)

  Timer {
    interval: 500
    repeat: true
    running: Number(card.row.duration || 0) > 0 && !card.hovered && card.remaining > 0
    onTriggered: {
      card.remaining -= interval
      if (card.remaining <= 0) card.expired()
    }
  }

  height: plate.borderTop + plate.borderBottom + contentPadding * 2
          + Math.max(thumb.height, column.implicitHeight)

  HoverHandler { id: hover }

  BorderSurface {
    id: plate
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    borderSpec: Border.surfaceSpec("notifications", "border", card.critical ? Commons.Color.urgent : Commons.Color.popups.border,
                                   Math.max(1, Style.space(2)))
  }

  // Under the content so links in the body get their clicks first.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (mouse.button === Qt.LeftButton) card.activated()
      else card.dismissed()
    }
  }

  Row {
    id: layout
    anchors { left: parent.left; right: parent.right; top: parent.top
              leftMargin: plate.contentLeftInset + Style.space(12)
              rightMargin: plate.contentRightInset + Style.space(12)
              topMargin: plate.contentTopInset + card.contentPadding }
    spacing: Style.space(12)

    // The sender's image, else the icon resolved for its app, else the first
    // letter of the app.
    Item {
      id: thumb
      readonly property real slot: Style.space(40)
      width: slot
      height: slot

      // Only what the sender handed over and what is installed:
      // Quickshell.iconPath answers "" for a missing icon when asked to check,
      // where a bare image://icon/ URL would draw a checkerboard.
      readonly property string sent: /^image:\/\/qsimage\/[0-9]+\/[0-9]+$/.test(String(card.row.image || ""))
                                     ? String(card.row.image) : Security.localImageUrl(card.row.image)
      function entryIcon(name) {
        var value = String(name || "")
        if (!value) return ""
        if (value.charAt(0) === "/") return Util.fileUrl(value)
        return Quickshell.iconPath(value, true)
      }
      readonly property var sources: {
        var entry = DesktopEntries.heuristicLookup(String(card.row.app || ""))
        var found = [sent, entryIcon(card.row.appIcon), entry ? entryIcon(entry.icon) : ""]
        return found.filter(function(url, i) { return url && found.indexOf(url) === i })
      }
      property int failed: 0
      onSourcesChanged: failed = 0
      readonly property string best: sources[failed] || ""
      readonly property bool photo: best !== "" && best === sent
      readonly property bool pictured: picture.status === Image.Ready && best !== ""

      Rectangle {
        anchors.fill: parent
        visible: !thumb.pictured
        radius: Style.cornerRadius
        color: Style.normalFillFor(card.textColor, card.accentColor, Commons.Color.urgent)

        Text {
          textFormat: Text.PlainText
          anchors.centerIn: parent
          text: String(card.row.app || "?").substring(0, 1).toUpperCase()
          color: card.dimColor
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.weight: Font.DemiBold
        }
      }

      Image {
        id: picture
        anchors.fill: parent
        visible: thumb.pictured
        source: thumb.best
        onStatusChanged: if (status === Image.Error && thumb.failed < thumb.sources.length) thumb.failed += 1
        // A photo fills its square; an app icon keeps its own shape.
        fillMode: thumb.photo ? Image.PreserveAspectCrop : Image.PreserveAspectFit
        sourceSize.width: thumb.slot * 2
        sourceSize.height: thumb.slot * 2
        asynchronous: true
        // A sender may write each picture to the same path (cover art, say).
        cache: !(thumb.photo && thumb.best.indexOf("file:") === 0)
      }
    }

    Column {
      id: column
      width: layout.width - thumb.width - layout.spacing
      spacing: Style.space(3)

      // Title, and when it arrived / the close mark, which share one spot.
      Item {
        width: parent.width
        height: Math.max(title.implicitHeight, closeMark.implicitHeight)

        Text {
          id: title
          textFormat: Text.PlainText
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(1, parent.width - Math.max(stamp.implicitWidth, closeMark.implicitWidth) - Style.space(8))
          text: String(card.row.summary || card.row.app || "")
          color: card.textColor
          font.family: Style.font.family
          font.pixelSize: Style.font.title
          font.bold: true
          wrapMode: Text.Wrap
          maximumLineCount: card.hovered ? 8 : 3
          elide: Text.ElideRight
        }

        Text {
          id: stamp
          textFormat: Text.PlainText
          anchors.right: parent.right
          anchors.verticalCenter: title.verticalCenter
          text: card.ageText
          color: card.dimColor
          opacity: card.hovered ? 0 : 1
          visible: opacity > 0.01
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          Behavior on opacity { NumberAnimation { duration: card.fade } }
        }

        Text {
          id: closeMark
          textFormat: Text.PlainText
          anchors.right: parent.right
          anchors.verticalCenter: title.verticalCenter
          text: "✕"
          color: closeArea.containsMouse ? card.textColor : card.dimColor
          opacity: card.hovered ? 1 : 0
          visible: opacity > 0.01
          font.pixelSize: Math.round(Style.font.caption * 1.44)
          Behavior on opacity { NumberAnimation { duration: card.fade } }

          MouseArea {
            id: closeArea
            anchors.fill: parent
            anchors.margins: -Style.space(4)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.dismissed()
          }
        }
      }

      // StyledText, not RichText: it covers the tags Markup lets through,
      // keeps links clickable, and can still end a long body in an ellipsis.
      Text {
        width: parent.width
        visible: card.hasBody
        textFormat: Text.StyledText
        text: String(card.row.bodyRich || "")
        color: card.bodyColor
        linkColor: Commons.Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        wrapMode: Text.Wrap
        maximumLineCount: card.hovered ? 8 : 2
        elide: Text.ElideRight
        // Second gate: Markup already drops anchors it will not vouch for.
        onLinkActivated: function(url) { Security.openExternalUrl(url) }
      }

      Row {
        visible: card.buttons.length > 0
        topPadding: Style.space(5)
        spacing: Style.space(6)

        Repeater {
          model: card.buttons

          delegate: Rectangle {
            id: button
            required property var modelData
            width: label.implicitWidth + Style.space(20)
            height: label.implicitHeight + Style.space(8)
            radius: Style.cornerRadius
            color: buttonArea.containsMouse ? Style.hoverFillFor(card.textColor, card.accentColor, Commons.Color.urgent)
                                            : Style.normalFillFor(card.textColor, card.accentColor, Commons.Color.urgent)

            Text {
              id: label
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: button.modelData[1]
              color: buttonArea.containsMouse ? card.textColor : card.bodyColor
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }

            MouseArea {
              id: buttonArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: card.actionPicked(button.modelData[0])
            }
          }
        }
      }
    }
  }
}
