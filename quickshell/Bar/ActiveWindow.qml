// Focused window: application icon plus elided title.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Theme
import qs.Components
import qs.Services

Item {
    id: root

    property int maxWidth: 260

    readonly property var toplevel: Hyprland.activeToplevel
    readonly property string appClass: {
        if (!toplevel || !toplevel.lastIpcObject) return "";
        return toplevel.lastIpcObject.class || "";
    }
    readonly property string title: toplevel && toplevel.title ? toplevel.title : ""

    // Hyprland does not always clear the active toplevel when focus moves to an
    // empty workspace, so the bar kept displaying the last focused window's title
    // over a bare desktop. Requiring the remembered window to actually live on the
    // focused workspace makes the stale case resolve to "Desktop".
    readonly property bool onFocusedWorkspace: {
        if (!toplevel || !toplevel.workspace || !Hyprland.focusedWorkspace) return false;
        return toplevel.workspace.id === Hyprland.focusedWorkspace.id;
    }
    readonly property bool hasWindow: toplevel !== null && title !== "" && onFocusedWorkspace

    readonly property var entry: appClass !== "" ? DesktopEntries.heuristicLookup(appClass) : null
    readonly property string iconName: entry && entry.icon ? entry.icon : appClass.toLowerCase()

    Accessible.name: hasWindow ? title : "Desktop"
    readonly property real naturalWidth: Math.min(maxWidth, label.implicitWidth + (image.visible ? image.implicitWidth + Theme.spaceSm : 0))
    implicitWidth: Math.min(maxWidth, row.implicitWidth)
    implicitHeight: Theme.barIslandHeight - Theme.spaceSm
    clip: true

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spaceSm

        IconImage {
            id: image
            visible: root.hasWindow && source !== ""
            implicitSize: 17
            source: Quickshell.iconPath(root.iconName, true)
        }

        Text {
            id: label
            Layout.maximumWidth: Theme.compact ? Math.max(0, root.width - (image.visible ? image.width + Theme.spaceSm : 0))
                                               : root.maxWidth - 24
            text: root.hasWindow ? root.title : "Desktop"
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Theme.weightBold
            color: root.hasWindow ? Theme.foreground : Theme.foregroundDim
        }
    }

    BrixTooltip {
        anchorItem: root
        text: root.title
        visible: Theme.compact && root.hasWindow && label.truncated && hover.containsMouse
    }

    MouseArea {
        id: hover
        hoverEnabled: Theme.compact
        anchors.fill: parent
        cursorShape: root.hasWindow ? Qt.PointingHandCursor : Qt.ArrowCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mev => {
            if (!root.hasWindow) return;
            if (mev.button === Qt.MiddleButton)
                Hypr.closeWindow(root.toplevel.address);
            else
                Hypr.focusWindow(root.toplevel.address);
        }
    }
}
