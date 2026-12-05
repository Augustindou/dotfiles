// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/notifications/Markup.js
// Rendering only the safe subset of the body markup the spec allows. Dropped:
// the browser source lifting and deck grouping.
.pragma library
.import "Security.js" as Security

var ALLOWED = ["b", "i", "u", "s", "em", "strong"]

var ENTITIES = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " " }

// The body is markup, so senders escape it ("Tom &amp; Jerry"); decode before
// escaping again. Up to three passes, because relays stack escapes.
function decodeEntities(text) {
  var out = Security.bounded(text, Security.MAX_BODY)
  for (var i = 0; i < 3; i++) {
    var once = decodeOnce(out)
    if (once === out) break
    out = once
  }
  return out
}

function decodeOnce(text) {
  return String(text || "")
    .replace(/&#(\d{1,7});/g, function(_, n) {
      var code = parseInt(n, 10)
      return (code > 0 && code < 0x110000) ? String.fromCodePoint(code) : _
    })
    .replace(/&#x([0-9a-f]{1,6});/gi, function(_, n) {
      var code = parseInt(n, 16)
      return (code > 0 && code < 0x110000) ? String.fromCodePoint(code) : _
    })
    .replace(/&([a-z]+);/gi, function(whole, name) {
      var hit = ENTITIES[String(name).toLowerCase()]
      return hit === undefined ? whole : hit
    })
}

function escapeAll(text) {
  return String(text || "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
}

// Everything is escaped first, then only the allowed tags are put back, so
// anything else ("<3") survives as literal text.
function unescapeAllowed(text) {
  var out = text
  for (var i = 0; i < ALLOWED.length; i++) {
    var tag = ALLOWED[i]
    out = out.replace(new RegExp("&lt;" + tag + "&gt;", "gi"), "<" + tag + ">")
    out = out.replace(new RegExp("&lt;/" + tag + "&gt;", "gi"), "</" + tag + ">")
  }
  out = out.replace(/&lt;br\s*\/?&gt;/gi, "<br/>")
  // Anchors keep only their href, and only when Security allows it. A refused
  // link keeps its text and loses its click.
  out = out.replace(/&lt;a\s+href=(?:&quot;|")([^"&]+)(?:&quot;|")[^&]*&gt;([\s\S]*?)&lt;\/a&gt;/gi,
                    function (whole, href, label) {
                      var safe = Security.safeExternalUrl(href)
                      return safe ? '<a href="' + safe + '">' + label + '</a>' : label
                    })
  return out
}

function linkify(escaped) {
  return escaped.replace(/(https?:\/\/[^\s<]+)/g, function(url) {
    var safe = Security.safeHttpUrl(decodeEntities(url))
    return safe ? '<a href="' + safe.replace(/&/g, '&amp;') + '">' + url + '</a>' : url
  })
}

// The body as drawn: the permitted subset, newlines honoured, and bare URLs
// made clickable unless the sender wrote its own links.
function render(body) {
  var text = decodeEntities(body)
  // StyledText has no <em>.
  var out = unescapeAllowed(escapeAll(text)).replace(/<(\/?)em>/gi, "<$1i>")
  if (!/<a\b/i.test(out)) out = linkify(out)
  return out.replace(/\r?\n/g, "<br/>")
}
