pragma Singleton
// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/Commons/I18n.qml
// Trimmed to English only: the strings the ported panels use, copied from
// Omarchy's default/i18n/en/shell.json into strings.json next to this file.
// Use as I18n.t("common.search"), with .arg(...) for %1 holes, and
// I18n.tn(key, count) for an entry with plural forms.
import QtQuick
import Quickshell
import Quickshell.Io
import "Plural.js" as Plural
import "Numbers.js" as Numbers

QtObject {
  id: root

  readonly property string language: "en"
  readonly property string formatLocale: "en-US"
  readonly property string decimal: "."
  readonly property string zeroDigit: "0"
  readonly property bool rightToLeft: false

  property var strings: ({})

  property FileView stringsFile: FileView {
    path: Quickshell.shellPath("commons/strings.json")
    blockLoading: true
    onLoaded: {
      try {
        root.strings = JSON.parse(text())
      } catch (e) {
        console.warn("I18n: cannot parse strings.json:", e)
      }
    }
  }

  // The optional fallback is what the JS models pass as their English text.
  function t(key, fallback) {
    var value = root.strings[key]
    if (value && typeof value === "object") value = value.other
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  // The form of a plural entry for count ({"one": ..., "other": ...}).
  function tn(key, count, fallback) {
    var value = Plural.pick(root.strings[key], "en", count)
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  // A number written plainly, rounded to `decimals` if given.
  function formatNumber(value, decimals) {
    return Numbers.format(value, decimals, root.decimal, root.zeroDigit)
  }
}
