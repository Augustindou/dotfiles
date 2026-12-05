// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/osd/OsdModel.js
// Trimmed to the icons this OSD shows: volume, microphone, brightness.

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value))
}

// The widest glyph `iconFor` can return. The progress OSD sizes its icon
// column to it so the bar keeps its place as the icon changes.
var widestIcon = ""

function iconFor(name, percent) {
  var n = String(name || "").toLowerCase()
  if (n === "volume-muted") return ""
  if (n === "microphone-muted") return "\u{f036d}"
  if (n === "microphone") return "\u{f036c}"
  if (n === "brightness") return "\u{f0379}"
  if (percent <= 0) return ""
  if (percent <= 33) return ""
  if (percent <= 66) return ""
  return ""
}

// value: 0..max, or "" for an icon and message only (mic mute).
function stateForShow(iconName, message, rawValue, max) {
  var maxValue = Math.max(1, max || 100)
  var parsedValue = parseInt(rawValue, 10)
  var hasProgress = rawValue !== "" && !isNaN(parsedValue) && message === ""
  var value = hasProgress ? clamp(parsedValue, 0, maxValue) : 0
  var percent = hasProgress ? Math.round(value * 100 / maxValue) : -1

  return {
    iconKey: String(iconName || "").toLowerCase(),
    maxValue: maxValue,
    hasProgress: hasProgress,
    value: value,
    message: String(message || (hasProgress ? percent + "%" : "")),
    icon: iconFor(iconName, percent)
  }
}
