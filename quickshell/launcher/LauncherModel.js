// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/menu/MenuModel.js
// Trimmed to what our launcher uses: the menu file parser, the tree helpers
// and the search ranking. Dropped: the user extension file, translations,
// guards (when/checked/disabled), alt/ctrl stand-ins, bash providers, dmenu
// and keybindings. Added: frequent-app ranking, the calculator trigger and
// the snippets file parser.

function stripJsonc(raw) {
  return String(raw || "")
    .replace(/^\s*\/\/[^\n]*(\n|$)/gm, "")
    .replace(/,(\s*[}\]])/g, "$1")
}

function normalizeAliases(value) {
  if (Array.isArray(value)) return value.filter(function(v) { return v })
  if (typeof value === "string" && value) return [value]
  return []
}

// kind: "action" (runs `action`), otherwise "menu" (a submenu). `confirm`
// asks for a second Enter before running the action.
function normalizeItem(id, raw) {
  var value = raw || {}
  var parent = value.parent
  if (parent === undefined)
    parent = id.indexOf(".") >= 0 ? id.split(".").slice(0, -1).join(".") : "root"
  if (id === "root") parent = ""

  return {
    id: id,
    parent: parent,
    kind: value.action ? "action" : "menu",
    icon: value.icon || "",
    label: value.label || id,
    title: value.title || "",
    description: value.description || "",
    action: value.action || "",
    provider: value.provider || "",
    confirm: value.confirm === true,
    aliases: normalizeAliases(value.aliases),
    important: value.important === true
  }
}

// null when the text is not a menu at all (a file caught mid-save).
function readMenuJsonc(raw) {
  var stripped = stripJsonc(raw)
  if (!stripped.trim()) return []

  var parsed
  try {
    parsed = JSON.parse(stripped)
  } catch (e) {
    return null
  }
  if (typeof parsed !== "object" || parsed === null || Array.isArray(parsed)) return null

  var out = []
  for (var id in parsed) {
    var entry = parsed[id]
    if (!entry || typeof entry !== "object" || Array.isArray(entry)) continue
    out.push(normalizeItem(id, entry))
  }
  return out
}

function rootItem() {
  return { id: "root", parent: "", kind: "menu", icon: "", label: "Go", title: "", description: "", action: "", provider: "", confirm: false, aliases: [], important: false }
}

// items: id -> item, itemOrder: ids in file order. Extra rows (apps,
// snippets) are appended after the menu file's own rows.
function buildItems(menuRows, extraRows) {
  var items = ({})
  var order = []
  var sources = [[rootItem()], menuRows || [], extraRows || []]
  for (var s = 0; s < sources.length; s++) {
    for (var i = 0; i < sources[s].length; i++) {
      var entry = sources[s][i]
      if (!entry || !entry.id || items[entry.id]) continue
      entry.order = order.length
      items[entry.id] = entry
      order.push(entry.id)
    }
  }
  return { items: items, itemOrder: order }
}

function item(items, id) {
  return items && items[id] ? items[id] : null
}

function depthFor(items, id) {
  var depth = 0
  var current = item(items, id)
  var guard = 0

  while (current && current.parent && current.parent !== "root" && guard < 32) {
    depth += 1
    current = item(items, current.parent)
    guard += 1
  }

  return depth
}

function pathFor(items, id) {
  var labels = []
  var current = item(items, id)
  var guard = 0

  while (current && current.id !== "root" && guard < 32) {
    labels.unshift(current.label)
    current = item(items, current.parent)
    guard += 1
  }

  return labels.join(" › ")
}

function parentPathFor(items, id) {
  var entry = item(items, id)
  if (!entry || !entry.parent || entry.parent === "root") return ""
  return pathFor(items, entry.parent)
}

function isDescendantOf(items, id, ancestorId) {
  if (ancestorId === "root") return id !== "root"

  var current = item(items, id)
  var guard = 0
  while (current && current.parent && guard < 32) {
    if (current.parent === ancestorId) return true
    current = item(items, current.parent)
    guard += 1
  }

  return false
}

function childCount(items, itemOrder, id) {
  var count = 0
  var order = Array.isArray(itemOrder) ? itemOrder : []
  for (var i = 0; i < order.length; i++) {
    var entry = item(items, order[i])
    if (entry && entry.parent === id) count += 1
  }
  return count
}

function searchableToken(value) {
  return String(value || "").replace(/[._-]+/g, " ")
}

function leafIdFor(id) {
  var parts = String(id || "").split(".")
  return parts.length > 0 ? parts[parts.length - 1] : id
}

function nameSearchText(entry) {
  if (!entry) return ""
  var aliases = []
  var values = Array.isArray(entry.aliases) ? entry.aliases : []
  for (var i = 0; i < values.length; i++) aliases.push(searchableToken(values[i]))
  return [entry.label, searchableToken(leafIdFor(entry.id)), aliases.join(" ")].join(" ").toLowerCase()
}

function termInSearchWords(term, text) {
  var words = String(text || "").toLowerCase().split(/\s+/)
  for (var i = 0; i < words.length; i++) {
    if (words[i] === term) return true
  }
  return false
}

function termPrefixesWord(term, text) {
  if (!term) return false
  var words = String(text || "").toLowerCase().split(/\s+/)
  for (var i = 0; i < words.length; i++) {
    if (words[i].indexOf(term) === 0) return true
  }
  return false
}

function descriptionTextMatches(query, text) {
  var terms = String(query || "").toLowerCase().trim().split(/\s+/)
  for (var i = 0; i < terms.length; i++) {
    if (terms[i] && !termInSearchWords(terms[i], text)) return false
  }
  return true
}

function matchesQuery(entry, query) {
  if (!entry || entry.id === "root") return false

  var nameText = nameSearchText(entry)
  var descriptionText = String(entry.description || "").toLowerCase()
  var terms = String(query || "").toLowerCase().trim().split(/\s+/)

  for (var i = 0; i < terms.length; i++) {
    if (!terms[i]) continue
    if (nameText.indexOf(terms[i]) >= 0) continue
    if (termInSearchWords(terms[i], descriptionText)) continue
    // A snippet's text matches anywhere, not only on whole words.
    if (entry.kind === "snippet" && descriptionText.indexOf(terms[i]) >= 0) continue
    return false
  }

  return true
}

// Lower is better. `uses` is how often an app was launched from here: it
// moves an app up within its match tier (up to 4 of the 10 points between
// tiers), never above a better match.
function searchScore(items, entry, query, uses) {
  var needle = String(query || "").toLowerCase().trim()
  var label = entry.label.toLowerCase()
  var nameText = nameSearchText(entry)
  var descriptionText = String(entry.description || "").toLowerCase()
  var score = 80

  if (label === needle) score = entry.parent === "root" ? 2 : 0
  // An installed app whose name contains the query as a whole word ("zen"
  // for Zen Browser) beats exact-labeled menu entries.
  else if (entry.kind === "app" && label.split(/\s+/).indexOf(needle) >= 0) score = 0
  else if (label.indexOf(needle) === 0) score = 10
  else if (entry.kind === "app" && termPrefixesWord(needle, label)) score = 12
  else if (label.indexOf(needle) >= 0) score = 30
  else if (nameText.indexOf(needle) >= 0) score = 40
  else if (descriptionTextMatches(needle, descriptionText)) score = 60
  else if (entry.kind === "snippet" && descriptionText.indexOf(needle) >= 0) score = 60

  if (entry.kind === "app") score -= 5 + usageBonus(uses)

  // An important entry wins ties with equal matches, never a better match.
  if (entry.important) score -= 1

  // Within a tier, a shallower entry wins; at equal depth a submenu beats an action.
  var opensMenu = entry.kind === "menu"
  return score * 10000000 + depthFor(items, entry.id) * 100000 + (opensMenu ? 0 : 50000) + entry.order
}

function usageBonus(uses) {
  var n = Number(uses) || 0
  return n <= 0 ? 0 : Math.min(4, Math.floor(Math.log(n + 1) / Math.LN2))
}

function displayRow(items, itemOrder, entry, detail, score, section) {
  return {
    itemId: entry.id,
    kind: entry.kind,
    icon: entry.icon,
    appIcon: entry.appIcon || "",
    appId: entry.appId || "",
    label: entry.label,
    target: entry.id,
    detail: detail || "",
    path: pathFor(items, entry.id),
    childCount: entry.kind === "menu" ? childCount(items, itemOrder, entry.id) : 0,
    action: entry.action || "",
    confirm: entry.confirm === true,
    score: score || 0,
    section: section || ""
  }
}

// An action that opens one of this shell's own windows ("shell:wifi") is
// handled in-process instead of through a shell.
function shellAction(action) {
  var match = /^shell:([A-Za-z0-9._-]+)$/.exec(String(action || ""))
  return match ? match[1] : ""
}

// ---- Calculator -----------------------------------------------------------

// Worth asking qalc about: "=" in front (anything goes), plain arithmetic
// ("2+2", "(3*4)^2"), a function call ("sqrt(2)") or a conversion
// ("10 usd to eur", "5 km in miles"). Anything else with letters is a search.
function looksLikeMath(query) {
  var q = String(query || "").trim()
  if (!q) return false
  if (q.charAt(0) === "=") return q.length > 1
  if (!/\d/.test(q)) return false
  if (/^[\d\s.,+\-*/^%×÷()!]+$/.test(q)) return /\d\s*[+\-*/^%×÷!]|[)!]\s*[+\-*/^%×÷]|\(/.test(q)
  if (/^\s*[\d.,]+\s*[a-zA-Z$€£%°]+(\s+[a-zA-Z$€£°]+)?\s+(to|in)\s+[a-zA-Z$€£°]+\s*$/.test(q)) return true
  return /^[\d\s.,+\-*/^%×÷()!]*\b(sqrt|sin|cos|tan|log|ln|exp|abs|round|floor|ceil)\s*\(/.test(q)
}

function calcExpression(query) {
  var q = String(query || "").trim()
  return q.charAt(0) === "=" ? q.slice(1).trim() : q
}

// qalc -t prints the bare result. Nothing useful when it only echoes the
// input back or reports an error.
function calcResult(query, output) {
  var text = String(output || "").trim().split("\n").pop().trim()
  if (!text || /error|warning/i.test(text)) return ""
  if (text.replace(/\s+/g, "") === calcExpression(query).replace(/\s+/g, "")) return ""
  return text
}

// ---- Snippets -------------------------------------------------------------

// Icon files, one path per line, to { name: best path }. Best: scalable SVG,
// then the largest PNG size directory (hicolor/256x256/...), then pixmaps.
function indexIcons(raw) {
  var best = {}
  var rank = {}
  var lines = String(raw || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var path = lines[i]
    var match = path.match(/\/([^\/]+)\.(png|svg)$/)
    if (!match) continue
    var size = path.match(/\/(\d+)x\d+(@\d+x)?\//)
    var score = match[2] === "svg" ? 100000 : (size ? parseInt(size[1], 10) : 1)
    if (!(match[1] in rank) || score > rank[match[1]]) {
      rank[match[1]] = score
      best[match[1]] = path
    }
  }
  return best
}

// One snippet per line: `name = expansion`. `\n` in the expansion is a line
// break, `#` starts a comment line, blank lines are skipped.
function parseSnippets(raw) {
  var lines = String(raw || "").split("\n")
  var out = []
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i]
    if (!line.trim() || line.trim().charAt(0) === "#") continue
    var eq = line.indexOf("=")
    if (eq <= 0) continue
    var name = line.slice(0, eq).trim()
    var text = line.slice(eq + 1).replace(/^ /, "").replace(/\\n/g, "\n")
    if (name && text) out.push({ name: name, text: text })
  }
  return out
}
