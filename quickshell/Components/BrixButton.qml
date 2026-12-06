// Chunky text (optionally icon+text) button.
//
// Interaction feedback is physical rather than decorative: on press the card
// travels into its own shadow, which is the neo-brutalist idiom.

import QtQuick
import QtQuick.Layouts
import qs.Theme

Item {
    id: root

    property string text: ""
    property string icon: ""            // nerd-font glyph
    property color accent: Theme.surface
    // The colour behind this button, for choosing an outline that separates it
    // from it. Rows with their own fill should pass theirs.
    property color behind: Theme.surface
    // Ink for the surface this button actually is, not for the page it sits on.
    // Defaulting to Theme.foreground meant a button given a light accent drew
    // light text on it in dusk — every accent in both palettes is light, so
    // "accent + no textColor" was wrong every time. textOn also handles error,
    // which is light in dawn and dark in dusk and so needs opposite ink in each.
    property color textColor: Theme.textOn(accent)
    property bool active: false
    property color activeAccent: Theme.primary
    property int radius: Theme.radiusSm
    property int hPadding: Theme.spaceMd
    property int vPadding: Theme.spaceSm
    property int fontSize: Theme.fontMd
    property real maximumLabelWidth: Infinity
    property int shadowOffset: Theme.shadowSm
    property bool enabled: true
    property alias hovered: mouse.containsMouse
    property alias pressed: mouse.pressed

    signal clicked()
    signal rightClicked()

    implicitWidth: row.implicitWidth + hPadding * 2
    implicitHeight: Math.max(row.implicitHeight + vPadding * 2, 24)
    opacity: enabled ? 1 : 0.45

    BrixCard {
        id: card
        anchors.fill: parent
        radius: root.radius
        shadowOffset: root.pressed ? 0 : root.shadowOffset
        // Travel into the shadow on press.
        x: root.pressed ? root.shadowOffset : 0
        y: root.pressed ? root.shadowOffset : 0
        color: root.active ? root.activeAccent
             : root.hovered ? Qt.darker(root.accent, Theme.dark ? 0.85 : 1.06)
             : root.accent
        // A button is its outline in this design, so the outline has to separate
        // it from whatever it is sitting on — which the button cannot see, and
        // so is told. The default is the ordinary panel surface.
        borderColor: Theme.outlineFor(card.color, root.behind)
        border.width: root.active ? Theme.borderThick : Theme.border

        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on x { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }
        Behavior on y { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }
    }

    RowLayout {
        id: row
        parent: card
        anchors.centerIn: parent
        spacing: Theme.spaceSm

        Text {
            visible: root.icon !== ""
            text: root.icon
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize + 2
            color: root.active ? Theme.textOn(root.activeAccent) : root.textColor
        }

        Text {
            id: label
            visible: root.text !== ""
            Layout.maximumWidth: root.maximumLabelWidth
            text: root.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize
            font.weight: Theme.weightBold
            color: root.active ? Theme.textOn(root.activeAccent) : root.textColor
        }
    }

    BrixTextHint {
        parent: root
        hoverEnabled: label.truncated && isFinite(root.maximumLabelWidth)
        text: root.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mev => {
            if (mev.button === Qt.RightButton) root.rightClicked();
            else root.clicked();
        }
    }
}
