// Notification bell with unread badge. Opens its own popover, hanging under
// itself, now that it sits in the bar segment with the other indicators.

import QtQuick
import Quickshell
import qs.Theme
import qs.Components
import qs.Services

Item {
    id: root

    property var originScreen: null
    readonly property string label: "Notifications"
    readonly property string glyph: Notifs.doNotDisturb ? "󰂛" : (Notifs.hasUnread ? "󱅫" : "󰂚")
    readonly property bool handlesWheel: false
    readonly property alias tooltip: hint.text
    Accessible.name: label
    implicitWidth: Theme.compact ? 25 : 22
    implicitHeight: 22

    readonly property bool popoverOpen: Panels.isOpen("notifications")

    // Computed on click, not bound: mapToItem is not a dependency QML can
    // track, so as a binding it would answer with the position the item had
    // before the layout ran — which is 0, against the left of the screen.
    function centreX() { return root.mapToItem(null, root.width / 2, 0).x; }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontLg
        color: root.popoverOpen ? Theme.primary
             : Notifs.doNotDisturb ? Theme.foregroundDim : Theme.foreground
        opacity: mouse.containsMouse ? 0.65 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
    }

    // Unread count badge.
    BrixCard {
        visible: Notifs.unreadCount > 0
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: Theme.compact ? 0 : -3
        anchors.topMargin: Theme.compact ? 0 : -3
        width: Math.max(13, badge.implicitWidth + 5)
        height: 13
        radius: Theme.radiusPill
        color: Theme.error
        shadowOffset: 0

        Text {
            id: badge
            anchors.centerIn: parent
            text: Notifs.unreadCount > 9 ? "9+" : Notifs.unreadCount
            font.family: Theme.fontFamily
            font.pixelSize: 8
            font.weight: Theme.weightHeavy
            // The badge is Theme.error, light in dawn and dark in dusk, so its
            // ink has to be chosen against it rather than assumed.
            color: Theme.textOn(Theme.error)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mev => root.activate(mev.button, root.centreX(), root.originScreen)
    }

    function activate(button, anchorX, screen) {
        if (button === Qt.RightButton) Notifs.doNotDisturb = !Notifs.doNotDisturb;
        else if (button === Qt.MiddleButton) Notifs.clearHistory();
        else Panels.togglePopover("notifications", anchorX, screen);
    }

    BrixTooltip {
        id: hint
        text: Notifs.doNotDisturb
              ? "Do not disturb  ·  right-click to resume"
              : (Notifs.count > 0
                 ? Notifs.count + " notification" + (Notifs.count === 1 ? "" : "s")
                   + "  ·  middle-click clears"
                 : "No notifications")
        visible: mouse.containsMouse && !root.popoverOpen
        anchorItem: root
    }
}
