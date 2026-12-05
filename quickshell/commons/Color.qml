pragma Singleton
// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/Commons/Color.qml
// Rewritten: Omarchy reads its theme's colors.toml / shell.toml; here every
// color comes from our Theme.qml (Ristretto). Omarchy token -> ours:
//   foreground -> foreground    background -> background
//   accent     -> accent        urgent     -> red
//   warning    -> yellow        muted      -> muted
//   popups: background, foreground text, accent border
//   tooltip: dark background, foreground text and border
import QtQuick
import qs

QtObject {
  id: root

  readonly property color foreground: Theme.foreground
  readonly property color background: Theme.background
  readonly property color accent: Theme.accent
  readonly property color urgent: Theme.red
  readonly property color warning: Theme.yellow
  readonly property color muted: Theme.muted

  // Omarchy's per-theme overrides from shell.toml. Always empty here; Border
  // still reads it, and falls back to the colors above.
  readonly property var shellValues: ({})

  readonly property QtObject popups: QtObject {
    readonly property color background: root.background
    readonly property color text: root.foreground
    readonly property color border: root.accent
  }

  readonly property QtObject tooltip: QtObject {
    readonly property color background: Theme.darkBackground
    readonly property color text: root.foreground
    readonly property color border: root.foreground
  }

  // The launcher, clipboard and emoji pickers (launcher/). Omarchy's
  // defaults: accent border like the panels, a half-dark scrim, a faint
  // foreground fill and the accent text on the selected row.
  readonly property QtObject menu: QtObject {
    readonly property color background: root.background
    readonly property color text: root.foreground
    readonly property color border: root.accent
    readonly property color scrim: Qt.rgba(Theme.darkerBackground.r, Theme.darkerBackground.g, Theme.darkerBackground.b, 0.5)
    readonly property color selectedBackground: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.08)
    readonly property color selectedText: root.accent
    readonly property color selectedBorder: "transparent"
  }
}
