// A visual-only tooltip. Long track and device names may cover neighboring
// controls on a narrow screen, so the tooltip must let pointer events through.
import QtQuick
import qs.Theme

Item {
    id: hint
    property bool hoverEnabled: true
    property string text: ""
    property bool aboveControl: false

    HoverHandler { id: hover; parent: hint.parent; enabled: hint.hoverEnabled }

    Loader {
        id: overlay
        parent: hint.Window.contentItem
        active: hint.visible && hover.hovered && hint.hoverEnabled
        z: 10000
        x: parent ? Math.max(0, Math.min(hover.point.scenePosition.x - width / 2, parent.width - width)) : 0
        y: {
            if (!parent) return 0;
            if (hint.aboveControl) {
                const top = hint.parent.mapToItem(parent, 0, 0).y;
                const above = top - height - Theme.spaceXs;
                if (above >= 0) return above;
            }
            const below = hover.point.scenePosition.y + Theme.spaceMd;
            return below + height <= parent.height ? below
                 : Math.max(0, hover.point.scenePosition.y - height - Theme.spaceMd);
        }
        sourceComponent: BrixCard {
            implicitWidth: Math.min(label.implicitWidth + Theme.spaceMd * 2,
                                    overlay.parent ? overlay.parent.width - Theme.spaceXl * 2 : 1)
            implicitHeight: label.implicitHeight + Theme.spaceSm * 2
            radius: Theme.radiusSm
            color: Theme.surfaceDeep
            shadowOffset: Theme.shadowSm
            Accessible.role: Accessible.ToolTip
            Accessible.name: hint.text

            Text {
                id: label
                anchors.centerIn: parent
                width: parent.width - Theme.spaceMd * 2
                text: hint.text
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Theme.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Theme.weightBold
            }
        }
    }
}
