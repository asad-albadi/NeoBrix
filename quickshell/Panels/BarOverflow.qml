// A projection of the clipped entries on the originating bar. Hardware state
// and click/wheel actions still belong to the same tray items and indicators.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Bar
import "../Bar/TrayActions.js" as TrayActions
import qs.Components
import qs.Services
import qs.Theme

BrixPopup {
    id: root
    panel: "barOverflow"
    alignment: "topAnchor"
    anchorX: Panels.popoverAnchorX
    scrimEnabled: false
    contentWidth: fitWidth(300)
    contentHeight: fitHeight(list.contentHeight + Theme.spaceMd * 2)
    readonly property var owner: Panels.overflowOwner
    readonly property alias trayMenu: menu
    onPanelClosed: menu.close()
    onPanelOpened: list.contentY = 0
    TrayMenu { id: menu }

    BrixCard {
        anchors.fill: parent
        color: Theme.surfaceAlt
        radius: Theme.radiusMd
        Flickable {
            id: list
            anchors.fill: parent
            anchors.margins: Theme.spaceMd
            contentWidth: width
            contentHeight: entries.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            Column {
                id: entries
                width: list.width
                spacing: Theme.spaceXs
                Repeater {
                    model: root.owner ? root.owner.overflowStatus : []
                    delegate: Entry { status: modelData }
                }
                Repeater {
                    model: root.owner ? root.owner.overflowTray : []
                    delegate: Entry { tray: modelData }
                }
            }
        }
    }

    component Entry: Rectangle {
        id: entry
        required property var modelData
        property var tray: null
        property var status: null
        readonly property string label: status ? status.label : tray ? (tray.tooltipTitle || tray.title || tray.id || "Tray item") : ""
        width: parent ? parent.width : 0
        height: Math.max(28, caption.implicitHeight + Theme.spaceSm * 2)
        radius: Theme.radiusXs
        color: mouse.containsMouse || activeFocus ? Theme.surfaceDeep : Theme.surface
        Accessible.name: label
        Accessible.role: Accessible.Button
        Accessible.description: status ? status.tooltip : label
        activeFocusOnTab: true
        onActiveFocusChanged: if (activeFocus) {
            const nearest = Math.max(y + height - list.height, Math.min(list.contentY, y));
            list.contentY = Math.max(0, Math.min(list.contentHeight - list.height, nearest));
        }
        function activate(button) {
            if (status) status.activate(button, root.anchorX, root.owner.screen);
            else if (tray) TrayActions.activate(tray, button, menu, entry);
        }
        Accessible.onPressAction: activate(Qt.LeftButton)
        Keys.onReturnPressed: activate(Qt.LeftButton)
        Keys.onSpacePressed: activate(Qt.LeftButton)
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spaceSm
            anchors.rightMargin: Theme.spaceMd
            spacing: Theme.spaceSm
            IconImage {
                visible: entry.tray !== null
                implicitSize: 18
                source: entry.tray ? entry.tray.icon : ""
            }
            Text {
                visible: entry.status !== null
                Layout.preferredWidth: 24
                horizontalAlignment: Text.AlignHCenter
                text: entry.status ? (entry.status.glyph || "󰁹") : ""
                color: Theme.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
            }
            Text {
                id: caption
                Layout.fillWidth: true
                text: entry.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                color: Theme.foreground
            }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: event => entry.activate(event.button)
            onWheel: event => {
                if (!entry.status || !entry.status.handlesWheel) { event.accepted = false; return; }
                if (event.angleDelta.y > 0) entry.status.wheelUp();
                else entry.status.wheelDown();
            }
        }
        BrixTextHint {
            text: entry.status ? entry.status.tooltip : entry.label
            hoverEnabled: entry.status !== null || caption.truncated
        }
    }
}
