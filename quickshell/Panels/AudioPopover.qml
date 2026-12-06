// Output control, hanging under the speaker glyph: level, mute, and which sink
// the machine plays through.
//
// The Control Center's LevelsCard covers the same ground alongside everything
// else; this is the one-click path to it. Both read the same Audio service, so
// there is no second copy of the logic to drift.

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Theme
import qs.Components
import qs.Services

BrixPopup {
    id: root

    panel: "audio"
    alignment: "topAnchor"
    // No scrim: dimming the whole screen behind a card this small is heavier
    // than what it is for, and the bar stays live underneath it.
    scrimEnabled: false
    anchorX: Panels.popoverAnchorX
    contentWidth: fitWidth(300)
    contentHeight: fitHeight(104 + (picker.offersChoice
                         ? 20 + Math.min(Audio.sinks.length, 4) * 26 : 0))

    BrixCard {
        anchors.fill: parent
        radius: Theme.radiusLg
        color: Theme.surfaceAlt
        shadowOffset: Theme.shadowMd

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spaceMd
            spacing: Theme.spaceSm

            SectionHeader { text: "OUTPUT"; icon: "󰕾"; Layout.fillWidth: true }

            Text {
                Layout.fillWidth: true
                text: Audio.hasSink ? Audio.sinkName
                    : Theme.compact && picker.offersChoice ? "Choose an output device" : "No output device"
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Theme.weightBold
                color: Theme.foreground
            }

            RowLayout {
                visible: !Theme.compact || Audio.hasSink
                Layout.fillWidth: true
                spacing: Theme.spaceSm

                BrixIconButton {
                    icon: Audio.volumeIcon
                    tooltip: Audio.muted ? "Unmute" : "Mute"
                    size: 24
                    accent: Audio.muted ? Theme.error : Theme.surface
                    onClicked: Audio.toggleMute()
                }

                BrixSlider {
                    Layout.fillWidth: true
                    enabled: Audio.hasSink
                    value: Audio.volume
                    accent: Audio.muted ? Theme.surfaceDeep : Theme.pink
                    onMoved: v => Audio.setVolume(v)
                }

                Text {
                    text: Math.round(Audio.volume * 100) + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Theme.weightBold
                    color: Theme.foregroundDim
                }
            }

            SectionHeader {
                visible: picker.offersChoice
                text: "DEVICES"
                Layout.fillWidth: true
            }

            AudioDeviceList {
                id: picker
                hasDefault: Audio.hasSink
                devices: Audio.sinks
                current: Audio.sink
                onPicked: node => Audio.setDefaultSink(node)
            }

            Item { Layout.fillHeight: true; visible: !Theme.compact || !picker.offersChoice }
        }
    }
}
