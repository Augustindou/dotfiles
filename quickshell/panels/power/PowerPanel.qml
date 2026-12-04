// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/panels/power
// Trimmed to the battery state and the power profile picker. The subtitle
// is the time left (or until full) from UPower. Dropped: the stats rows,
// the 24-hour battery history, the charge limit (omarchy-battery-limit) and
// the rotating status phrases. Profiles are set straight through
// power-profiles-daemon (Quickshell's PowerProfiles), not through
// omarchy-powerprofiles-set.
import QtQuick
import Quickshell.Services.UPower
import qs
import qs.ui
import qs.commons
import qs.commons as Commons

Panel {
  id: root
  moduleName: "power"

  property int profileIndex: 0
  property bool cursorActive: false

  readonly property var device: UPower.displayDevice
  readonly property bool batteryPresent: !!(device && device.isPresent)
  readonly property int percent: batteryPresent ? Math.round(device.percentage * 100) : 0
  readonly property bool charging: batteryPresent && device.state === UPowerDeviceState.Charging
  readonly property bool full: batteryPresent && (device.state === UPowerDeviceState.FullyCharged
    || (!UPower.onBattery && percent >= 100))

  // Profiles power-profiles-daemon offers, in Omarchy's order.
  readonly property var profiles: PowerProfiles.hasPerformanceProfile
    ? ["power-saver", "balanced", "performance"]
    : ["power-saver", "balanced"]
  readonly property string activeProfile: {
    switch (PowerProfiles.profile) {
      case PowerProfile.PowerSaver: return "power-saver"
      case PowerProfile.Performance: return "performance"
      default: return "balanced"
    }
  }

  // "3h 2m"; "" when UPower has no estimate yet.
  function duration(seconds) {
    var minutes = Math.round(seconds / 60)
    if (!(minutes > 0)) return ""
    var h = Math.floor(minutes / 60)
    var m = minutes % 60
    if (h === 0) return m + "m"
    return m === 0 ? h + "h" : h + "h " + m + "m"
  }

  // The subtitle under the panel title.
  readonly property string statusText: {
    if (!batteryPresent) return "No battery"
    if (full) return "Fully charged"
    if (charging) {
      var toFull = duration(device.timeToFull)
      return toFull !== "" ? toFull + " until full" : "Charging"
    }
    if (UPower.onBattery) {
      var left = duration(device.timeToEmpty)
      return left !== "" ? left + " left" : "On battery"
    }
    return "Plugged in"
  }

  function batteryIcon() {
    return Icons.battery(percent, charging || full)
  }

  function profileIcon(name) {
    if (name === "power-saver") return "󰌪"
    if (name === "performance") return "󰓅"
    return "󰊚"
  }

  function profileLabel(name) {
    if (name === "power-saver") return Commons.I18n.t("power.profilePowerSaver", "Power-saver")
    if (name === "performance") return Commons.I18n.t("power.profilePerformance", "Performance")
    return Commons.I18n.t("power.profileBalanced", "Balanced")
  }

  function setProfile(name) {
    if (name === "power-saver") PowerProfiles.profile = PowerProfile.PowerSaver
    else if (name === "performance") PowerProfiles.profile = PowerProfile.Performance
    else PowerProfiles.profile = PowerProfile.Balanced
  }

  // h/l (and j/k) walk the profile buttons; Enter picks one.
  function moveCursor(dx, dy) {
    var step = dx !== 0 ? dx : dy
    profileIndex = Math.max(0, Math.min(profiles.length - 1, profileIndex + step))
  }

  onOpenedChanged: {
    if (!opened) return
    var idx = profiles.indexOf(activeProfile)
    profileIndex = idx >= 0 ? idx : 0
    cursorActive = false
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.cursorActive = true; return }
        root.moveCursor(dx, dy)
      }
      onActivateRequested: if (root.cursorActive) root.setProfile(root.profiles[root.profileIndex])
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(14)

        // ---------- Hero: battery icon · title/status · percentage ----------
        Item {
          width: parent.width
          implicitHeight: Math.max(heroIcon.implicitHeight, heroLabels.implicitHeight, heroPercent.implicitHeight)

          Text {
            id: heroIcon
            textFormat: Text.PlainText
            text: root.batteryIcon()
            color: root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.display
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
          }

          Column {
            id: heroLabels
            anchors.left: heroIcon.right
            anchors.leftMargin: Style.heroTitleInset(heroIcon.width)
            anchors.right: heroPercent.left
            anchors.rightMargin: Style.space(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(2)

            Text {
              text: Commons.I18n.t("power.battery", "Battery")
              textFormat: Text.PlainText
              color: root.bar.foreground
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.title
              font.bold: true
              elide: Text.ElideRight
              width: parent.width
            }

            Text {
              textFormat: Text.PlainText
              text: root.statusText.toUpperCase()
              color: Qt.darker(root.bar.foreground, 1.4)
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 1.2
              elide: Text.ElideRight
              width: parent.width
            }
          }

          Text {
            id: heroPercent
            visible: root.batteryPresent
            textFormat: Text.PlainText
            text: root.percent + "%"
            color: root.percent < 10 && !root.charging ? Theme.red
              : root.percent < 20 && !root.charging ? Theme.orange
              : root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.displayLarge
            font.bold: true
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        // ---------- Power profile picker ----------
        PanelSeparator {
          foreground: root.bar.foreground
        }

        Column {
          width: parent.width
          spacing: Style.space(10)

          PanelSectionHeader {
            text: Commons.I18n.t("power.powerProfile", "POWER PROFILE")
            foreground: root.bar.foreground
            fontFamily: root.bar.fontFamily
          }

          Row {
            id: profileRow
            width: parent.width
            spacing: Style.space(6)

            readonly property real cellWidth: (width - spacing * (root.profiles.length - 1)) / root.profiles.length

            Repeater {
              model: root.profiles

              Button {
                required property var modelData
                required property int index
                width: profileRow.cellWidth
                iconText: root.profileIcon(String(modelData))
                iconSize: Style.font.title
                text: root.profileLabel(String(modelData))
                fontSize: Style.font.bodySmall
                foreground: root.bar.foreground
                fontFamily: root.bar.fontFamily
                horizontalPadding: Style.spacing.controlPaddingX
                verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
                bordered: true
                active: root.activeProfile === modelData
                hasCursor: root.cursorActive && root.profileIndex === index
                onClicked: root.setProfile(String(modelData))
                onHovered: function(h) {
                  if (h) {
                    root.cursorActive = true
                    root.profileIndex = index
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
