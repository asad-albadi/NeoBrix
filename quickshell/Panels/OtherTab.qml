import QtQuick
import QtQuick.Layouts
import qs.Theme
import qs.Components
import qs.Services

Item {
    implicitHeight: settings.implicitHeight

    ColumnLayout {
        id: settings
        anchors.fill: parent
        spacing: Theme.spaceMd

        Text {
            text: "OTHER SETTINGS"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontLg
            font.weight: Theme.weightHeavy
            color: Theme.foreground
        }

        BrixCard {
            Layout.fillWidth: true
            Layout.preferredHeight: appearance.implicitHeight + Theme.spaceMd * 2
            radius: Theme.radiusMd
            color: Theme.surface
            shadowOffset: Theme.shadowSm

            ColumnLayout {
                id: appearance
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceSm

                Text {
                    text: "APPEARANCE"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Theme.weightHeavy
                    color: Theme.foreground
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    Text {
                        text: "COLOR PALETTE"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Theme.weightHeavy
                        color: Theme.foregroundDim
                    }

                    Item { Layout.fillWidth: true }

                    BrixSelect {
                        Layout.preferredWidth: 180
                        options: [
                            { label: "NeoBrix original", value: "neobrix" },
                            { label: "LifeBinder", value: "lifebinder" }
                        ]
                        value: Theme.family
                        onPicked: value => Theme.setFamily(value)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    Text {
                        text: "MODE"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Theme.weightHeavy
                        color: Theme.foregroundDim
                    }

                    Item { Layout.fillWidth: true }

                    BrixSelect {
                        Layout.preferredWidth: 180
                        options: [
                            { label: "Light (Dawn)", value: "dawn" },
                            { label: "Dark (Dusk)", value: "dusk" }
                        ]
                        value: Theme.mode
                        onPicked: value => Theme.setMode(value)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    Text {
                        text: "LAYOUT"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Theme.weightHeavy
                        color: Theme.foregroundDim
                    }

                    Item { Layout.fillWidth: true }

                    BrixSelect {
                        Layout.preferredWidth: 180
                        options: [
                            { label: "Classic NeoBrix", value: "classic" },
                            { label: "Compact", value: "compact" },
                            { label: "Lean", value: "lean" }
                        ]
                        value: Theme.layout
                        onPicked: value => Theme.setLayout(value)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: Theme.applying ? "Applying application colors…"
                          : (Theme.applicationError || "Desktop and supported apps")
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    color: Theme.foregroundDim
                }
            }
        }

        BrixCard {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.compact ? workspace.implicitHeight + Theme.spaceMd * 2 : 142
            radius: Theme.radiusMd
            color: Theme.surface
            shadowOffset: Theme.shadowSm

            ColumnLayout {
                id: workspace
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceSm

                Text {
                    text: "PER-MONITOR WORKSPACES"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Theme.weightHeavy
                    color: Theme.foreground
                }

                Text {
                    Layout.fillWidth: true
                    text: "Each display receives its own local workspace set. Workspace keys, scrolling and the bar follow the focused display."
                    wrapMode: Text.WordWrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Theme.weightBold
                    color: Theme.foregroundDim
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spaceSm

                    BrixButton {
                        text: WorkspaceMode.enabled ? "ON" : "OFF"
                        icon: "󰔡"
                        active: WorkspaceMode.enabled
                        activeAccent: Theme.primary
                        accent: Theme.surfaceAlt
                        onClicked: WorkspaceMode.setEnabled(!WorkspaceMode.enabled)
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "SPACES PER DISPLAY"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Theme.weightHeavy
                        color: Theme.foregroundDim
                    }

                    BrixSelect {
                        Layout.preferredWidth: 82
                        Layout.minimumWidth: 82
                        Layout.maximumWidth: 82
                        options: [3, 5, 10]
                        value: WorkspaceMode.spaces
                        onPicked: value => WorkspaceMode.setSpaces(value)
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
    Component.onCompleted: WorkspaceMode.refresh()
}
