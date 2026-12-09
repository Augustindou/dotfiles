// A tray app's menu, drawn like the panels' popup menus (ui/PopupMenuRow) in
// the same KeyboardPanel as the bar's other panels: a click outside or Escape
// closes it, and only one bar panel is open at a time. Submenus open in place,
// with a back row on top.
// Keys: Up/Down (j/k) move, Enter or Right (l) picks or opens a submenu,
// Left (h) or Escape goes back, Escape at the top closes.

import QtQuick
import Quickshell
import qs.ui
import qs.commons
import qs.commons as Commons

Panel {
    id: root

    // The tray icon the menu hangs under, and its tray item.
    property Item openFor: null
    property var trayItem: null
    // The icon row: where the card hangs before any icon was clicked.
    property Item fallbackAnchor: null
    // Submenus walked into: [{ handle, title }].
    property var stack: []
    // Keyboard cursor over the rows (back row included), -1 = none.
    property int cursor: -1

    readonly property var currentHandle: stack.length > 0 ? stack[stack.length - 1].handle : (trayItem ? trayItem.menu : null)

    anchorItem: openFor || fallbackAnchor

    function toggleFor(target, item) {
        if (opened && openFor === target) {
            close();
            return;
        }
        stack = [];
        cursor = -1;
        trayItem = item;
        openFor = target;
        open();
    }

    onOpenedChanged: if (!opened) {
        stack = [];
        cursor = -1;
    }

    function enter(entry) {
        stack = stack.concat([{ handle: entry, title: entry.text }]);
        cursor = 0;
    }

    function back() {
        stack = stack.slice(0, -1);
        cursor = 0;
    }

    // The rows the cursor walks: the back row, then entries that aren't
    // separators. Each is a function that picks it.
    function rows() {
        const list = [];
        if (stack.length > 0) list.push({ back: true });
        for (const entry of opener.children.values) {
            if (!entry.isSeparator) list.push({ entry: entry });
        }
        return list;
    }

    function pick(row, intoSubmenu) {
        if (!row) return;
        if (row.back) {
            back();
            return;
        }
        const entry = row.entry;
        if (!entry.enabled) return;
        if (entry.hasChildren) {
            enter(entry);
        } else if (!intoSubmenu) {
            entry.triggered();
            close();
        }
    }

    QsMenuOpener {
        id: opener
        menu: root.currentHandle
    }

    KeyboardPanel {
        id: panel
        anchorItem: root.anchorItem
        owner: root
        bar: root.bar
        open: root.opened
        focusTarget: panel.loadedContent
        padding: Style.spacing.sm
        contentWidth: panel.fittedContentWidth(Math.max(Style.space(160), column.widest))
        contentHeight: panel.fittedContentHeight(column.implicitHeight)

        content: PanelKeyCatcher {
            anchors.fill: parent
            implicitHeight: column.implicitHeight

            onMoveRequested: function (dx, dy) {
                const rows = root.rows();
                if (dx > 0) {
                    root.pick(rows[root.cursor], true);
                } else if (dx < 0) {
                    if (root.stack.length > 0) root.back();
                } else if (rows.length > 0) {
                    root.cursor = root.cursor < 0 ? (dy > 0 ? 0 : rows.length - 1) : (root.cursor + dy + rows.length) % rows.length;
                }
            }
            onActivateRequested: root.pick(root.rows()[root.cursor], false)
            onCloseRequested: root.stack.length > 0 ? root.back() : root.close()
        }
    }

    // Outside the lazy content so the card's size is known before it shows.
    Column {
        id: column

        property real widest: 0

        parent: panel.loadedContent
        width: parent ? parent.width : 0

        PopupMenuRow {
            visible: root.stack.length > 0
            width: column.width
            text: "‹  " + (root.stack.length > 0 ? root.stack[root.stack.length - 1].title : "")
            highlighted: root.cursor === 0
            onTriggered: root.back()
            onContentWidthChanged: column.widest = Math.max(column.widest, contentWidth)
        }

        Repeater {
            model: opener.children

            delegate: Item {
                id: slot

                required property QsMenuEntry modelData
                required property int index

                // This row's place in root.rows().
                readonly property int rowIndex: {
                    let n = root.stack.length > 0 ? 1 : 0;
                    const all = opener.children.values;
                    for (let i = 0; i < index; i++) {
                        if (!all[i].isSeparator) n++;
                    }
                    return n;
                }

                width: column.width
                height: modelData.isSeparator ? separator.height + Style.spacing.xs * 2 : row.height

                PanelSeparator {
                    id: separator
                    visible: slot.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                }

                PopupMenuRow {
                    id: row
                    visible: !slot.modelData.isSeparator
                    width: parent.width
                    text: String(slot.modelData.text || "").replace(/_(?=\S)/, "")
                    opacity: slot.modelData.enabled ? 1 : 0.4
                    highlighted: root.cursor === slot.rowIndex
                    checked: slot.modelData.buttonType !== QsMenuButtonType.None && slot.modelData.checkState === Qt.Checked
                    submenu: slot.modelData.hasChildren
                    submenuBefore: false
                    onContentWidthChanged: column.widest = Math.max(column.widest, contentWidth)
                    onTriggered: root.pick({ entry: slot.modelData }, false)
                }
            }
        }
    }
}
