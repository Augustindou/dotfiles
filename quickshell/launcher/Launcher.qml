// Ported from Omarchy (MIT), github.com/omacom/omarchy, shell/plugins/menu/Menu.qml
// The launcher: one search line over one list, keyboard first. Rows come from
// launcher/menu.jsonc (capture, settings, system, ...), the installed apps
// (DesktopEntries) and ~/.local/share/shell/snippets.txt; a calculator row (qalc) sits on
// top while the query looks like math.
//
// Kept from Omarchy: the menu tree and its search ranking, the card, the
// keys (type to search, arrows / Ctrl+J/K to move, Enter acts, Right opens a
// submenu, Left / Backspace on an empty line goes back, Esc clears then
// closes). Dropped: the user extension file, translations, `when:` guards,
// Alt/Ctrl stand-ins, bash providers, dmenu and keybindings modes, the app
// uninstall button. Added: frequent apps first (counts in
// ~/.local/state/shell/launcher.json), the calculator, snippets, and a second
// Enter to confirm Log Out / Reboot / Shut Down.
//
// Opened through shell.qml (`qs ipc call shell launcher`). Actions written
// "shell:<name>" are handed to shell.qml through shellAction().
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.commons
import qs.commons as Commons
import qs.ui
import "LauncherModel.js" as Model
import "AppSearch.js" as AppSearch

Item {
  id: root

  // Asks shell.qml to open one of its own windows (a panel, the clipboard).
  signal shellAction(string name)

  function open(menu) {
    root.openMenu(menu || "root")
  }

  function close() {
    root.cancel()
  }

  function toggle() {
    if (root.opened) root.cancel()
    else root.open("root")
  }

  property string fontFamily: Style.font.menuFamily
  readonly property string menuPath: Quickshell.shellPath("launcher/menu.jsonc")
  // Outside the repo: snippets hold personal details and the repo is public.
  readonly property string snippetsPath: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/shell/snippets.txt"
  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/shell"
  readonly property string usagePath: stateDir + "/launcher.json"
  readonly property string pasteScript: Quickshell.shellPath("../bin/shell-paste")

  property var menuRows: []
  property var snippetRows: []
  property var appUsage: ({})
  property bool opened: false
  property string activeMenu: "root"
  property string filterText: ""
  onFilterTextChanged: if (filterInput.text !== filterText) filterInput.text = filterText
  property int selectedIndex: 0
  property bool cursorActive: false
  property var items: ({})
  property var itemOrder: []
  property var navStack: []
  property var displayRows: []
  // The row waiting for its confirming second Enter.
  property string armedId: ""
  // The calculator's answer for calcQuery, "" when there is none.
  property string calcQuery: ""
  property string calcAnswer: ""

  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  property color selectedBorder: Commons.Color.menu.selectedBorder
  property var selectedBorderSpec: Border.surfaceSpec("menu", "selected-border", selectedBorder, 0)
  readonly property real rowReservedBorderLeft: Border.left(selectedBorderSpec)
  readonly property real rowReservedBorderRight: Border.right(selectedBorderSpec)
  readonly property int cornerRadius: Style.cornerRadius
  property int contentMargin: Style.spacing.panelPadding
  property int headerHeight: Math.max(Style.space(34), Style.font.title + Style.spacing.controlPaddingY * 2)
  property int contentSpacing: Style.spacing.md
  property int baseRowHeight: Math.max(Style.space(50), Style.font.body + Style.spacing.rowPaddingX * 2)
  property int detailRowHeight: Math.max(Style.space(58), Style.font.body + Style.font.caption + Style.spacing.rowPaddingX * 2)
  property int rowPeek: Math.round(baseRowHeight * 0.55)
  property int rowSpacing: Style.spacing.xs
  property int dividerHeight: Style.space(17)
  property bool searchDivider: false
  property int layoutSerial: 0

  property int cardWidth: Math.min(Style.space(360), panel.width - Style.gapsOut * 2)
  property int visibleRowsHeight: rowListHeight(layoutSerial, filterText, searchDivider)
  property int cardHeight: Math.min(contentMargin * 2 + headerHeight + contentSpacing + visibleRowsHeight, panel.height - Style.gapsOut * 2)

  function runAction(action) {
    var command = String(action || "")
    if (!command) return

    var name = Model.shellAction(command)
    if (name) {
      root.shellAction(name)
      return
    }

    Quickshell.execDetached(["sh", "-c", command])
  }

  // Snippets always show their text under the name.
  function showsDetail(itemId, detail) {
    return !!detail && (!!root.filterText || itemId === root.armedId || itemId.indexOf("snippets.") === 0)
  }

  function rowHeightForDetail(itemId, detail) {
    return root.showsDetail(itemId, detail) ? root.detailRowHeight : root.baseRowHeight
  }

  // Height the card can devote to rows before running off the screen, or
  // past the frozen top edge once a search has pinned the card in place.
  function availableRowsHeight() {
    var top = panel.cardTop >= 0 ? panel.cardTop : Style.gapsOut
    var available = panel.height - top - Style.gapsOut - root.contentMargin * 2 - root.headerHeight - root.contentSpacing
    if (panel.maxRowsHeight >= 0) available = Math.min(available, panel.maxRowsHeight)
    return Math.min(available, Math.round(panel.height * 0.7))
  }

  // When the rows don't all fit, end the card mid-row: a clipped row tells
  // the eye there is more below the fold.
  function foldedListHeight(totals, available) {
    var count = totals.length
    if (count === 0) return root.baseRowHeight
    if (totals[count - 1] <= available) return totals[count - 1]

    var peek = root.rowPeek
    var full = 0
    while (full < count && totals[full] <= available) full++
    while (full > 1 && totals[full - 1] + root.rowSpacing + peek > available) full--
    if (full < 1) return Math.max(available, root.baseRowHeight)

    return totals[full - 1] + root.rowSpacing + peek
  }

  function rowListHeight(_serial, _filter, _divider) {
    var rows = root.displayRows
    if (rows.length === 0) return root.baseRowHeight

    var totals = []
    var total = 0
    var previousSection = ""

    for (var i = 0; i < rows.length; i++) {
      var row = rows[i]
      if (i > 0) total += root.rowSpacing
      if (row.section === "drilldown" && previousSection !== "drilldown") total += root.dividerHeight
      total += root.rowHeightForDetail(row.itemId, row.detail)
      previousSection = row.section
      totals.push(total)
    }

    return foldedListHeight(totals, availableRowsHeight())
  }

  function item(id) {
    return root.items[id] || null
  }

  // ---- Rows ---------------------------------------------------------------

  function appRows() {
    var values = DesktopEntries.applications ? DesktopEntries.applications.values : []
    var rows = AppSearch.sortedEntries(values, "")
    var out = []
    for (var i = 0; i < rows.length; i++) {
      var entry = rows[i].entry
      var appId = String(entry.id || "")
      if (!appId) continue
      var subtext = AppSearch.entrySubtext(entry)
      var aliases = subtext ? [subtext] : []
      try {
        if (entry.keywords && typeof entry.keywords.join === "function") aliases = aliases.concat(entry.keywords)
      } catch (e) { }
      out.push({
        id: "apps." + appId, parent: "apps", kind: "app", icon: "",
        appIcon: String(entry.icon || ""), appId: appId,
        label: AppSearch.entryName(entry), title: "", description: subtext,
        action: "", provider: "", confirm: false, aliases: aliases, important: false
      })
    }
    return out
  }

  function snippetItems() {
    var out = []
    for (var i = 0; i < root.snippetRows.length; i++) {
      var snippet = root.snippetRows[i]
      out.push({
        id: "snippets." + i, parent: "snippets", kind: "snippet", icon: "󰅪",
        label: snippet.name, title: "", description: snippet.text.replace(/\s+/g, " "),
        action: "", snippet: snippet.text, provider: "", confirm: false, aliases: [], important: false
      })
    }
    return out
  }

  function rebuildItems() {
    var built = Model.buildItems(root.menuRows, root.appRows().concat(root.snippetItems()))
    root.items = built.items
    root.itemOrder = built.itemOrder
    if (root.opened) root.rebuildDisplay()
  }

  function uses(entry) {
    return entry && entry.kind === "app" ? (root.appUsage[entry.appId] || 0) : 0
  }

  function calcRow() {
    return {
      itemId: "calc", kind: "calc", icon: "󰃬", appIcon: "", appId: "",
      label: root.calcAnswer, target: "", detail: "= " + Model.calcExpression(root.calcQuery) + "  ·  Enter copies",
      path: "", childCount: 0, action: "", confirm: false, score: -1, section: ""
    }
  }

  function rebuildDisplay() {
    displayModel.clear()

    var active = root.item(root.activeMenu) ? root.activeMenu : "root"
    root.activeMenu = active
    var rows = []
    var query = root.filterText.trim()
    root.searchDivider = false

    if (query) {
      var currentRows = []
      var drilldownRows = []

      for (var i = 0; i < root.itemOrder.length; i++) {
        var entry = root.item(root.itemOrder[i])
        if (!entry || entry.id === "root") continue
        if (!Model.isDescendantOf(root.items, entry.id, active)) continue
        if (!Model.matchesQuery(entry, query)) continue

        var detail = entry.kind === "snippet" ? entry.description : Model.parentPathFor(root.items, entry.id)
        var row = Model.displayRow(root.items, root.itemOrder, entry, detail, Model.searchScore(root.items, entry, query, root.uses(entry)))
        if (entry.parent === active) currentRows.push(row)
        else drilldownRows.push(row)
      }

      var searchSort = function(a, b) {
        if (a.score !== b.score) return a.score - b.score
        return a.path.localeCompare(b.path)
      }

      currentRows.sort(searchSort)
      drilldownRows.sort(searchSort)
      root.searchDivider = currentRows.length > 0 && drilldownRows.length > 0
      if (root.searchDivider) {
        for (var d = 0; d < drilldownRows.length; d++) drilldownRows[d].section = "drilldown"
      }
      rows = currentRows.concat(drilldownRows)
      if (root.calcAnswer && root.calcQuery === query) rows.unshift(root.calcRow())
    } else {
      for (var j = 0; j < root.itemOrder.length; j++) {
        var child = root.item(root.itemOrder[j])
        if (!child || child.parent !== active) continue
        var childDetail = child.kind === "snippet" || root.armedId === child.id ? child.description : ""
        rows.push(Model.displayRow(root.items, root.itemOrder, child, childDetail, child.order))
      }

      // Apps: the ones used most first, then alphabetical.
      if (active === "apps") {
        rows.sort(function(a, b) {
          var aUses = root.appUsage[a.appId] || 0
          var bUses = root.appUsage[b.appId] || 0
          if (aUses !== bUses) return bUses - aUses
          var aLabel = String(a.label || "").toLowerCase()
          var bLabel = String(b.label || "").toLowerCase()
          if (aLabel < bLabel) return -1
          if (aLabel > bLabel) return 1
          return 0
        })
      }
    }

    root.displayRows = rows
    if (rows.length > 0) displayModel.append(rows)
    layoutSerial += 1

    if (root.selectedIndex >= displayModel.count) root.selectedIndex = Math.max(0, displayModel.count - 1)
    root.cursorActive = displayModel.count > 0

    Qt.callLater(function() {
      if (displayModel.count > 0) root.revealCursor()
    })
  }

  // Keep the next hidden row peeking past the cursor in the direction of travel.
  function revealCursor() {
    if (displayModel.count === 0) return
    resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)

    var row = resultList.itemAtIndex(root.selectedIndex)
    if (!row) return

    var reach = root.rowPeek + root.rowSpacing
    if (root.selectedIndex < displayModel.count - 1) {
      var maxY = Math.max(resultList.originY, resultList.originY + resultList.contentHeight - resultList.height)
      var overhang = row.y + row.height + reach - (resultList.contentY + resultList.height)
      if (overhang > 0) resultList.contentY = Math.min(resultList.contentY + overhang, maxY)
    }
    if (root.selectedIndex > 0) {
      var underhang = resultList.contentY - (row.y - reach)
      if (underhang > 0) resultList.contentY = Math.max(resultList.contentY - underhang, resultList.originY)
    }
  }

  function select(delta) {
    var count = displayModel.count
    if (count === 0) return

    root.disarmPointer()
    root.disarmConfirm()
    var from = cursorActive ? selectedIndex + delta : (delta < 0 ? count - 1 : 0)
    // Wrap at the ends, but a page jump stops at the edge.
    if (Math.abs(delta) > 1) from = Math.max(0, Math.min(count - 1, from))
    cursorActive = true
    selectedIndex = ((from % count) + count) % count
    revealCursor()
  }

  function setFilter(nextFilter) {
    panel.freezeCardTop()
    root.filterText = nextFilter
    root.selectedIndex = 0
    root.armedId = ""
    root.disarmPointer()
    var query = nextFilter.trim()
    if (Model.looksLikeMath(query)) {
      calcTimer.restart()
    } else {
      calcTimer.stop()
      root.calcQuery = ""
      root.calcAnswer = ""
    }
    root.rebuildDisplay()
  }

  function setActiveMenu(id, pushHistory, fromPointer) {
    panel.freezeCardTop()
    if (!root.item(id)) id = "root"
    if (pushHistory && id !== root.activeMenu) root.navStack = root.navStack.concat([root.activeMenu])
    root.activeMenu = id
    root.filterText = ""
    root.calcAnswer = ""
    root.armedId = ""
    root.selectedIndex = 0
    if (fromPointer) pointerGate.allowInitialSample()
    else root.disarmPointer()
    root.rebuildDisplay()
  }

  function goBack() {
    if (root.activeMenu === "root") return false

    if (root.navStack.length > 0) {
      var previous = root.navStack[root.navStack.length - 1]
      root.navStack = root.navStack.slice(0, root.navStack.length - 1)
      root.setActiveMenu(previous, false)
      return true
    }

    var active = root.item(root.activeMenu)
    root.setActiveMenu((active && active.parent) ? active.parent : "root", false)
    return true
  }

  function disarmConfirm() {
    if (!root.armedId) return
    root.armedId = ""
    root.rebuildDisplay()
  }

  // Ctrl+C or Shift+Enter on a snippet copies it instead of pasting.
  function copyIndex(index) {
    if (index < 0 || index >= displayModel.count) return
    var row = displayModel.get(index)
    if (row.kind !== "snippet") return
    var entry = root.item(row.itemId)
    root.finish()
    if (entry) root.paste(entry.snippet, true)
  }

  function activateIndex(index, fromPointer) {
    if (index < 0 || index >= displayModel.count) return

    var row = displayModel.get(index)
    if (row.kind === "menu") {
      root.setActiveMenu(row.target || row.itemId, true, fromPointer)
    } else if (row.kind === "app") {
      root.launchApp(row.appId)
    } else if (row.kind === "calc") {
      root.finish()
      root.paste(row.label, true)
    } else if (row.kind === "snippet") {
      var entry = root.item(row.itemId)
      root.finish()
      if (entry) root.paste(entry.snippet, false)
    } else if (row.confirm && root.armedId !== row.itemId) {
      // Log Out, Reboot, Shut Down: the first Enter only arms the row.
      root.armedId = row.itemId
      root.selectedIndex = index
      root.rebuildDisplay()
    } else {
      root.finish()
      root.runAction(row.action)
    }
  }

  function launchApp(appId) {
    var usage = Object.assign({}, root.appUsage)
    usage[appId] = (usage[appId] || 0) + 1
    root.appUsage = usage
    usageFile.setText(JSON.stringify({ apps: usage }, null, 2) + "\n")
    root.finish()
    // uwsm runs the desktop entry as its own unit; it knows Terminal=true too.
    Quickshell.execDetached(["uwsm", "app", "--", appId + ".desktop"])
  }

  // Copies text (copyOnly) or pastes it into the window that had focus. The
  // text goes over stdin, never through argv.
  function paste(text, copyOnly) {
    if (!text || pasteProc.running) return
    pasteProc.payload = text
    pasteProc.command = copyOnly ? [root.pasteScript, "--copy-only"] : [root.pasteScript]
    pasteProc.running = true
  }

  function finish() {
    root.opened = false
    root.filterText = ""
    root.armedId = ""
  }

  function cancel() {
    root.finish()
  }

  function openMenu(initialMenu) {
    activeMenu = root.item(initialMenu) ? initialMenu : "root"
    navStack = []
    filterText = ""
    calcQuery = ""
    calcAnswer = ""
    armedId = ""
    selectedIndex = 0
    cursorActive = true
    root.disarmPointer()
    opened = true
    rebuildDisplay()
    Qt.callLater(function() { filterInput.forceActiveFocus() })
  }

  ListModel { id: displayModel }

  function disarmPointer() {
    pointerGate.reset()
  }

  function selectUnderPointer(point) {
    resultList.forceLayout()
    var at = resultList.contentItem.mapFromItem(null, point.x, point.y)
    var index = resultList.indexAt(at.x, at.y)
    var row = resultList.itemAtIndex(index)
    if (row) root.selectFromPointer(index, row, row.mapFromItem(null, point.x, point.y))
  }

  function selectFromPointer(index, row, mouse) {
    if (!pointerGate.moved(row, mouse)) return
    if (index !== root.selectedIndex) root.disarmConfirm()
    root.cursorActive = true
    root.selectedIndex = index
  }

  function appIconSource(icon) {
    var name = String(icon || "")
    if (!name) return ""
    if (name.charAt(0) === "/") return "file://" + name
    if (root.iconIndex[name]) return "file://" + root.iconIndex[name]
    return Quickshell.iconPath(name, true)
  }

  // App icon name -> file, from hicolor and pixmaps in every XDG data dir.
  // Qt's themed lookup misses most app icons inside this shell (it comes back
  // empty for signal-desktop, which is right there in hicolor), so files win.
  // Rebuilt when the app list changes, for newly installed apps.
  property var iconIndex: ({})

  Process {
    id: iconIndexProc
    command: ["sh", "-c", "for d in \"${XDG_DATA_HOME:-$HOME/.local/share}\" $(printf %s \"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}\" | tr : ' '); do find -L \"$d/icons/hicolor\" \"$d/pixmaps\" -type f \\( -name '*.png' -o -name '*.svg' \\) 2>/dev/null; done"]
    stdout: StdioCollector {
      onStreamFinished: root.iconIndex = Model.indexIcons(text)
    }
  }

  PointerMoveGate {
    id: pointerGate
    referenceItem: card
  }

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() {
      rebuildDebounce.restart()
      iconIndexProc.running = true
    }
  }

  Timer {
    id: rebuildDebounce
    interval: 200
    onTriggered: root.rebuildItems()
  }

  Component.onCompleted: {
    stateDirProc.running = true
    iconIndexProc.running = true
    root.rebuildItems()
  }

  // The menu and snippets are hand-edited: saving them reloads the launcher.
  FileView {
    path: root.menuPath
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      var rows = Model.readMenuJsonc(text())
      if (rows === null) return
      root.menuRows = rows
      root.rebuildItems()
    }
  }

  FileView {
    path: root.snippetsPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      root.snippetRows = Model.parseSnippets(text())
      root.rebuildItems()
    }
  }

  Process {
    id: stateDirProc
    command: ["mkdir", "-p", root.stateDir]
  }

  FileView {
    id: usageFile
    path: root.usagePath
    printErrors: false
    atomicWrites: true
    onLoaded: {
      try {
        var data = JSON.parse(text())
        root.appUsage = data && data.apps && typeof data.apps === "object" ? data.apps : ({})
      } catch (e) {
        root.appUsage = ({})
      }
    }
  }

  // ---- Calculator ---------------------------------------------------------

  Timer {
    id: calcTimer
    interval: 120
    onTriggered: {
      var query = root.filterText.trim()
      if (!Model.looksLikeMath(query)) return
      calcProc.query = query
      calcProc.command = ["qalc", "-t", Model.calcExpression(query)]
      calcProc.running = true
    }
  }

  Process {
    id: calcProc
    property string query: ""
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (calcProc.query !== root.filterText.trim()) return
        var answer = Model.calcResult(calcProc.query, text)
        if (answer === root.calcAnswer && root.calcQuery === calcProc.query) return
        root.calcQuery = calcProc.query
        root.calcAnswer = answer
        root.selectedIndex = 0
        if (root.opened) root.rebuildDisplay()
      }
    }
  }

  Process {
    id: pasteProc
    property string payload: ""
    stdinEnabled: true
    onStarted: {
      write(payload)
      payload = ""
      stdinEnabled = false
    }
    onExited: stdinEnabled = true
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "shell-launcher"

    // The card opens centered. The first search keystroke or submenu move
    // freezes its top line; from then on it grows and shrinks downward
    // instead of re-centering on every resize.
    property int cardTop: -1
    property int maxRowsHeight: -1
    readonly property int centeredTop: Math.max(Style.gapsOut, Math.round((height - root.cardHeight) / 2))
    readonly property int effectiveCardTop: cardTop >= 0 ? cardTop : centeredTop
    function freezeCardTop() {
      if (shown && cardTop < 0) {
        cardTop = effectiveCardTop
        maxRowsHeight = root.visibleRowsHeight
      }
    }
    onShownChanged: if (!shown) { cardTop = -1; maxRowsHeight = -1 }
    onTargetScreenChanged: { cardTop = -1; maxRowsHeight = -1 }

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.cancel()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: Math.min(root.cardHeight, panel.height - Style.gapsOut - panel.effectiveCardTop)
      radius: root.cornerRadius
      anchors.horizontalCenter: parent.horizontalCenter
      y: panel.effectiveCardTop
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.BackButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.RightButton || mouse.button === Qt.BackButton) root.goBack()
        }
      }

      Item {
        id: keyCatcher
        anchors.fill: parent

        // Focus is on filterInput, which forwards every key here first.
        Keys.onPressed: function(event) {
          var ctrl = (event.modifiers & ~Qt.KeypadModifier) === Qt.ControlModifier
          if (event.key === Qt.Key_Escape) {
            if (root.armedId) root.disarmConfirm()
            else if (root.filterText) root.setFilter("")
            else root.cancel()
            event.accepted = true
          } else if (Util.copiesSelection(event)) {
            if (root.cursorActive) root.copyIndex(root.selectedIndex)
            event.accepted = true
          } else if (Util.editsFilter(event, root.filterText)) {
            root.setFilter(Util.editedFilter(event, root.filterText))
            event.accepted = true
          } else if ((event.key === Qt.Key_Backspace || Util.readingKey(event) === Qt.Key_Left) && !root.filterText) {
            root.goBack()
            event.accepted = true
          } else if (event.key === Qt.Key_Up || (ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P))) {
            root.select(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Down || (ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N))) {
            root.select(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Tab) {
            root.select(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Backtab) {
            root.select(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageUp) {
            root.select(-6)
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown) {
            root.select(6)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || Util.readingKey(event) === Qt.Key_Right) {
            if (root.cursorActive) root.activateIndex(root.selectedIndex)
            event.accepted = true
          }
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: root.contentSpacing

        Rectangle {
          width: parent.width
          height: root.headerHeight
          radius: root.cornerRadius
          color: "transparent"

          PanelActionButton {
            id: backButton
            visible: root.activeMenu !== "root"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            iconText: "←"
            tooltipText: Commons.I18n.t("common.back", "Back")
            foreground: Util.alpha(root.foreground, 0.55)
            hoverColor: root.selectedText
            fontFamily: root.fontFamily
            fontSize: Style.font.heading
            onClicked: root.goBack()
          }

          FilterInput {
            id: filterInput
            anchors.left: backButton.visible ? backButton.right : parent.left
            anchors.leftMargin: backButton.visible ? Style.spacing.sm : 0
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            keyHandler: keyCatcher
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            onTextChanged: if (text !== root.filterText) root.setFilter(text)
          }

          Text {
            textFormat: Text.PlainText
            anchors.fill: filterInput
            verticalAlignment: Text.AlignVCenter
            visible: !root.filterText && !filterInput.preeditText
            text: (root.activeMenu === "root" ? "Search" : ((root.item(root.activeMenu) || {}).label || "Search")) + "…"
            color: root.foreground
            opacity: 0.58
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            elide: Text.ElideRight
          }
        }

        Item {
          width: parent.width
          height: root.visibleRowsHeight

          ListView {
            id: resultList
            anchors.fill: parent
            model: displayModel
            clip: true
            spacing: root.rowSpacing
            boundsBehavior: Flickable.StopAtBounds

            WheelHandler {
              acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
              target: null
              onWheel: function(event) { Util.wheelScroll(resultList, event, root.baseRowHeight * 3) }
            }

            section.property: "section"
            section.criteria: ViewSection.FullString
            section.delegate: Item {
              required property string section

              width: ListView.view.width
              height: section === "drilldown" ? root.dividerHeight : 0
              visible: section === "drilldown"

              Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: Style.space(4)
                anchors.right: parent.right
                anchors.rightMargin: Style.space(4)
                anchors.verticalCenter: parent.verticalCenter
                height: Style.spacing.hairline
                color: Util.alpha(root.foreground, 0.2)
              }
            }

            delegate: BorderSurface {
              id: row
              required property int index
              required property string itemId
              required property string kind
              required property string icon
              required property string appIcon
              required property string label
              required property string detail
              required property bool confirm

              readonly property bool hasCursor: root.cursorActive && row.index === root.selectedIndex
              readonly property bool isApp: row.kind === "app"
              readonly property bool armed: row.itemId === root.armedId
              readonly property color textColor: row.armed ? Commons.Color.urgent : (row.hasCursor ? root.selectedText : root.foreground)

              width: ListView.view.width
              height: root.rowHeightForDetail(row.itemId, row.detail)
              radius: root.cornerRadius
              color: row.hasCursor ? root.selectedBackground : "transparent"
              borderSpec: row.hasCursor ? root.selectedBorderSpec : Border.none()

              Text {
                id: iconText
                textFormat: Text.PlainText
                visible: !row.isApp
                text: row.icon
                color: row.textColor
                font.family: root.fontFamily
                font.pixelSize: Style.font.iconLarge
                width: Style.space(36)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                anchors.left: parent.left
                anchors.leftMargin: root.rowReservedBorderLeft + Style.space(8)
                y: contentColumn.y + labelText.y + (labelText.height - height) / 2

                // Nerd Font icons overhang their advance to the right, so centre the ink.
                TextMetrics {
                  id: iconMetrics
                  font.family: iconText.font.family
                  font.pixelSize: iconText.font.pixelSize * 100
                  text: iconText.text
                }
                transform: Translate {
                  x: Math.round((iconMetrics.advanceWidth / 2 - (iconMetrics.tightBoundingRect.x + iconMetrics.tightBoundingRect.width / 2)) / 100)
                }
              }

              Image {
                visible: row.isApp
                width: Style.font.iconLarge
                height: Style.font.iconLarge
                fillMode: Image.PreserveAspectFit
                sourceSize.width: width * Screen.devicePixelRatio
                sourceSize.height: height * Screen.devicePixelRatio
                source: row.isApp ? root.appIconSource(row.appIcon) : ""
                asynchronous: true
                anchors.left: parent.left
                anchors.leftMargin: root.rowReservedBorderLeft + Style.space(8) + (Style.space(36) - width) / 2
                y: contentColumn.y + labelText.y + (labelText.height - height) / 2
              }

              Column {
                id: contentColumn
                anchors.left: iconText.right
                anchors.leftMargin: Style.space(6)
                anchors.right: trail.left
                anchors.rightMargin: Style.space(6)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(3)

                Text {
                  id: labelText
                  textFormat: Text.PlainText
                  width: parent.width
                  text: row.label
                  color: row.textColor
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.heading
                  font.weight: Font.Medium
                  elide: Text.ElideRight
                }

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  text: row.armed ? "Press Enter again to confirm" : row.detail
                  visible: row.armed || root.showsDetail(row.itemId, row.detail)
                  color: row.armed ? Commons.Color.urgent : root.foreground
                  opacity: row.armed ? 1 : 0.52
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideRight
                }
              }

              Text {
                id: trail
                textFormat: Text.PlainText
                width: Style.space(14)
                anchors.right: parent.right
                anchors.rightMargin: root.rowReservedBorderRight + Style.space(8)
                y: contentColumn.y + labelText.y + (labelText.height - height) / 2
                text: row.kind === "menu" ? "›" : ""
                color: row.hasCursor ? root.selectedText : root.foreground
                opacity: 0.36
                font.family: root.fontFamily
                font.pixelSize: Style.font.heading
              }

              MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.selectFromPointer(row.index, row, {
                  x: mouseArea.mouseX,
                  y: mouseArea.mouseY
                })
                onPositionChanged: function(mouse) {
                  root.selectFromPointer(row.index, row, mouse)
                }
                onClicked: function(mouse) {
                  root.cursorActive = true
                  root.selectedIndex = row.index
                  root.activateIndex(row.index, mouseArea.mapToItem(null, mouse.x, mouse.y))
                }
              }
            }
          }

          // Scroll scrims: fade the edges while content hides past them.
          Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Math.min(Style.space(28), parent.height / 2)
            visible: opacity > 0
            opacity: resultList.contentHeight > resultList.height
              ? Math.max(0, Math.min(1, (resultList.contentY - resultList.originY) / height))
              : 0
            gradient: Gradient {
              GradientStop { position: 0; color: root.background }
              GradientStop { position: 1; color: Util.alpha(root.background, 0) }
            }
          }

          Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.min(Style.space(28), parent.height / 2)
            visible: opacity > 0
            opacity: resultList.contentHeight > resultList.height
              ? Math.max(0, Math.min(1, (resultList.originY + resultList.contentHeight - resultList.height - resultList.contentY) / height))
              : 0
            gradient: Gradient {
              GradientStop { position: 0; color: Util.alpha(root.background, 0) }
              GradientStop { position: 1; color: root.background }
            }
          }

          Text {
            anchors.centerIn: parent
            visible: displayModel.count === 0
            textFormat: Text.PlainText
            text: root.filterText ? "No matches for " + root.filterText : "Nothing here"
            color: root.foreground
            opacity: 0.7
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            horizontalAlignment: Text.AlignHCenter
            width: parent.width
            elide: Text.ElideRight
          }
        }
      }
    }
  }
}
