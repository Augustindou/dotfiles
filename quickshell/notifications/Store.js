// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/notifications/Store.js
// Pure functions over notifications: what to keep from one, read defensively
// from an arbitrary sender. Dropped: persistence to disk, code / link
// detection, duplicate merging, Omarchy's own hints.
// Actions are kept as a JSON list of [identifier, label] pairs: the buttons.
.pragma library
.import "Security.js" as Security
.import "Markup.js" as Markup

var QSIMAGE = /^image:\/\/qsimage\/[0-9]+\/[0-9]+$/

// Everything a card draws and a history entry needs.
function snapshot(n, key, urgencyEnum) {
  var expire = Number(n.expireTimeout || 0)
  if (!isFinite(expire) || expire < 0) expire = 0
  // `-i some-icon` arrives as image "image://icon/some-icon": a theme name to
  // look up, not a picture (drawn raw it is a checkerboard). Pull the name out
  // before the qsimage check discards it. An absolute path is kept as that
  // path, once it passes Security.localImagePath.
  var img = Security.bounded(n.image, 256)
  var named = ""
  if (img.indexOf("image://icon/") === 0 && !/^image:\/\/icon\/(?:\/|file:)/i.test(img)) {
    named = img.substring("image://icon/".length)
    img = ""
  } else if (!QSIMAGE.test(img)) {
    // Read whole: a path cut short names another file.
    img = Security.localImagePath(n.image)
  }
  var hints = n.hints || {}
  return normalise({
    key: key,
    originalId: n.id || 0,
    // A terminal relaying a notification owns a window; its pid says which.
    senderPid: Number(hints["sender-pid"] || 0) || 0,
    transient: hints["transient"] === true || hints["transient"] === 1,
    app: Security.bounded(n.appName, Security.MAX_APP_NAME),
    // Else the desktop-entry hint, which names the app's .desktop file and so,
    // usually, its icon. normalise() drops it when it is a path (Chrome's).
    appIcon: Security.bounded(n.appIcon || named || n.desktopEntry, 256),
    summary: Security.bounded(n.summary, Security.MAX_SUMMARY),
    body: Security.bounded(n.body, Security.MAX_BODY),
    image: img,
    urgency: typeof n.urgency === "number" ? n.urgency : urgencyEnum.Normal,
    expireTimeout: expire,
    actions: buttons(n.actions),
    ts: Date.now() / 1000
  })
}

// The sender's actions other than "default" (that one is the card's click),
// as JSON [[identifier, label], ...]. At most four, labels kept short.
function buttons(actions) {
  var out = []
  var list = actions || []
  for (var i = 0; i < Math.min(list.length, Security.MAX_ACTIONS) && out.length < 4; i++) {
    var id = Security.bounded(String(list[i].identifier || ""), Security.MAX_ACTION_ID)
    var label = Security.bounded(String(list[i].text || ""), 48)
    if (id && id !== "default" && label) out.push([id, label])
  }
  return out.length ? JSON.stringify(out) : ""
}

// The fields an in-place update (replaces_id) must write through to the row.
var ROLES = ["originalId", "senderPid", "transient", "app", "appIcon", "summary", "body", "bodyRich",
             "image", "urgency", "expireTimeout", "duration", "ts", "actions"]

function applyTo(model, index, row) {
  var current = model.get(index)
  for (var i = 0; i < ROLES.length; i++) {
    var role = ROLES[i]
    if (current[role] !== row[role]) model.setProperty(index, role, row[role])
  }
}

// Every field a row can have, with its default. A ListModel fixes its roles
// from the first row it sees and silently drops keys that row lacked, so every
// row goes through normalise() and carries every field.
var SHAPE = {
  key: "", originalId: 0, senderPid: 0, transient: false, app: "", appIcon: "", summary: "", body: "",
  bodyRich: "", image: "", urgency: 1, expireTimeout: 0, duration: 0, ts: 0, restored: false,
  actions: ""
}

function normalise(row) {
  var out = {}
  for (var k in SHAPE) {
    var value = row ? row[k] : undefined
    if (typeof SHAPE[k] === "string") out[k] = Security.bounded(value, Security.MAX_BODY)
    else if (typeof SHAPE[k] === "number") out[k] = typeof value === "number" && isFinite(value) ? value : SHAPE[k]
    else out[k] = value === true
  }
  out.app = out.app.slice(0, Security.MAX_APP_NAME)
  out.summary = out.summary.slice(0, Security.MAX_SUMMARY)
  out.appIcon = /^[a-zA-Z0-9_.-]{1,256}$/.test(out.appIcon) ? out.appIcon : ""
  // qsimage is in-process pixels; anything else must be a local path the
  // policy accepts, kept in its one canonical spelling.
  out.image = QSIMAGE.test(out.image) ? out.image : Security.localImagePath(out.image)
  // Derived, never trusted.
  out.bodyRich = Markup.render(out.body)
  return out
}

// A row from history, shown again: no live sender, its picture may be gone
// (qsimage pixels die with the sender's object), and a short grace.
var RESTORE_GRACE = 20000
function restored(entry, key) {
  var row = normalise(entry)
  row.key = key
  if (QSIMAGE.test(row.image)) row.image = ""
  row.actions = ""
  row.duration = row.urgency === 2 ? 0 : RESTORE_GRACE
  row.restored = true
  return row
}
