// Tooltip rendered in its own popup surface so it is never clipped by the thin
// bar window it is anchored inside.

import QtQuick
import Quickshell
import qs.Theme

PopupWindow {
    id: root

    property string text: ""
    property Item anchorItem: null
    property int gap: Theme.spaceSm

    anchor.item: anchorItem
    anchor.rect.x: anchorItem ? Math.round(anchorItem.width / 2 - implicitWidth / 2) : 0
    anchor.rect.y: anchorItem ? anchorItem.height + gap : 0
    anchor.adjustment: PopupAdjustment.SlideX

    readonly property var output: Theme.compact && anchorItem ? anchorItem.QsWindow.window?.screen : null
    implicitWidth: Math.min(label.implicitWidth + Theme.spaceMd * 2,
                            output ? output.width - Theme.barMargin * 2 : Infinity)
    mask: Theme.compact ? emptyMask : null
    Region { id: emptyMask }
    implicitHeight: label.implicitHeight + Theme.spaceSm * 2 + Theme.shadowSm
    color: "transparent"

    BrixCard {
        width: root.implicitWidth - Theme.shadowSm
        height: root.implicitHeight - Theme.shadowSm
        radius: Theme.radiusSm
        shadowOffset: Theme.shadowSm
        color: Theme.surfaceDeep

        Text {
            id: label
            anchors.centerIn: parent
            width: Theme.compact ? parent.width - Theme.spaceMd * 2 : implicitWidth
            wrapMode: Theme.compact ? Text.Wrap : Text.NoWrap
            text: root.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            font.weight: Theme.weightBold
            color: Theme.foreground
        }
    }
}
