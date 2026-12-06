// Device selection shared by the speaker and microphone popovers.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Components
import qs.Theme

Flickable {
    id: root
    required property var devices
    required property var current
    required property bool hasDefault
    readonly property bool offersChoice: devices.length > 1 || (Theme.compact && !hasDefault && devices.length === 1)
    signal picked(var node)

    Layout.fillWidth: true
    Layout.fillHeight: Theme.compact && offersChoice
    Layout.minimumHeight: 0
    implicitHeight: rows.implicitHeight
    contentWidth: width
    contentHeight: rows.implicitHeight
    clip: Theme.compact
    interactive: Theme.compact && contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {
        policy: root.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
    }

    Column {
        id: rows
        width: root.width
        spacing: 2
        Repeater {
            model: root.offersChoice ? root.devices : []
            delegate: Item {
                required property var modelData
                id: rowRoot
                readonly property var node: modelData
                readonly property bool current: root.current === node

                width: rows.width
                implicitHeight: 24

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusXs
                    color: rowRoot.current ? Theme.secondary
                         : rowMouse.containsMouse ? Theme.surfaceDeep : "transparent"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spaceXs
                    anchors.rightMargin: Theme.spaceXs
                    spacing: Theme.spaceXs

                    Text {
                        id: deviceLabel
                        Layout.fillWidth: true
                        text: rowRoot.node
                              ? (rowRoot.node.nickname || rowRoot.node.description || rowRoot.node.name)
                              : ""
                        textFormat: Theme.compact ? Text.PlainText : Text.AutoText
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        color: rowRoot.current ? Theme.textOn(Theme.secondary) : Theme.foreground
                    }
                    Text {
                        visible: rowRoot.current
                        text: "󰄬"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.textOn(Theme.secondary)
                    }
                }

                BrixTextHint {
                    parent: rowRoot
                    hoverEnabled: Theme.compact && deviceLabel.truncated
                    text: deviceLabel.text
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(rowRoot.node)
                }
            }
        }
    }
}
