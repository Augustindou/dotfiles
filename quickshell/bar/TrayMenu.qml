// A tray app's right-click menu, drawn like the panels' popup menus
// (ui/PopupMenuRow) instead of as a Qt widgets menu. Submenus open in place,
// with a back row on top. Click outside or Escape: closed.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.ui
import qs.commons
import qs.commons as Commons

PopupWindow {
    id: root

    // The tray icon the menu hangs under, and its tray item.
    property Item openFor: null
    property var trayItem: null
    // Submenus walked into: [{ handle, title }].
    property var stack: []
    property real closedAt: 0
    property Item closedFor: null

    readonly property var currentHandle: stack.length > 0 ? stack[stack.length - 1].handle : (trayItem ? trayItem.menu : null)

    function toggle(target, item) {
        // The click that closed it (outside the grab) must not reopen it.
        if (!visible && closedFor === target && Date.now() - closedAt < 300) return;
        if (visible && openFor === target) {
            close();
            return;
        }
        stack = [];
        trayItem = item;
        openFor = target;
        visible = true;
    }

    function close() {
        if (!visible) return;
        closedFor = openFor;
        closedAt = Date.now();
        visible = false;
        openFor = null;
        stack = [];
    }

    function enter(entry) {
        stack = stack.concat([{ handle: entry, title: entry.text }]);
    }

    function back() {
        stack = stack.slice(0, -1);
    }

    visible: false
    color: "transparent"
    anchor.item: openFor
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Style.spacing.xs
    implicitWidth: surface.width
    implicitHeight: surface.height

    HyprlandFocusGrab {
        active: root.visible
        windows: [root]
        onCleared: root.close()
    }

    QsMenuOpener {
        id: opener
        menu: root.currentHandle
    }

    BorderSurface {
        id: surface

        width: Math.max(Style.space(160), column.widest + padding * 2)
        height: column.implicitHeight + padding * 2
        radius: Style.cornerRadius
        color: Commons.Color.popups.background
        borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)
        padding: Style.spacing.sm

        focus: root.visible
        Keys.onEscapePressed: root.stack.length > 0 ? root.back() : root.close()

        Column {
            id: column

            property real widest: 0

            x: surface.contentLeftInset
            y: surface.contentTopInset
            width: surface.width - surface.contentLeftInset - surface.contentRightInset

            PopupMenuRow {
                visible: root.stack.length > 0
                text: "‹  " + (root.stack.length > 0 ? root.stack[root.stack.length - 1].title : "")
                onTriggered: root.back()
                onContentWidthChanged: column.widest = Math.max(column.widest, contentWidth)
            }

            Repeater {
                model: opener.children

                delegate: Item {
                    id: slot

                    required property QsMenuEntry modelData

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
                        text: String(slot.modelData.text || "").replace(/_(?=\S)/, "")
                        opacity: slot.modelData.enabled ? 1 : 0.4
                        checked: slot.modelData.buttonType !== QsMenuButtonType.None && slot.modelData.checkState === Qt.Checked
                        submenu: slot.modelData.hasChildren
                        submenuBefore: false
                        onContentWidthChanged: column.widest = Math.max(column.widest, contentWidth)
                        onTriggered: {
                            const entry = slot.modelData;
                            if (!entry.enabled) return;
                            if (entry.hasChildren) {
                                root.enter(entry);
                            } else {
                                entry.triggered();
                                root.close();
                            }
                        }
                    }
                }
            }
        }
    }
}
