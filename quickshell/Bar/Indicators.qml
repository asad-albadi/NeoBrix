// Status row: keyboard layout, audio, microphone, bluetooth, network, battery.
//
// Each entry is present only when the corresponding hardware/service exists, so
// on a machine without them the row collapses and shows no dead icons. That is
// also why a popover is told where to appear instead of working it out from a
// fixed offset: which glyphs exist decides where any of them sits.
//
// Left-click opens that indicator's own popover; right-click still goes to the
// Control Center, which shows the same state with everything else around it.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.Theme
import qs.Components
import qs.Services

Item {
    id: root

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.barIslandHeight - Theme.spaceSm

    property var originScreen: null
    readonly property var availableItems: [keyboard, speaker, mic, bluetooth, awake, network, power].filter(item => item && item.available)
    property int directCount: availableItems.length
    readonly property var directItems: availableItems.slice(0, directCount)
    readonly property var battery: UPower.displayDevice

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spaceSm

        // ── keyboard layout ────────────────────────────────────────────────
        Glyph {
            id: keyboard
            label: "Keyboard"
            available: Keyboard.available
            glyph: Keyboard.label
            glyphSize: Theme.fontSm
            glyphWeight: Theme.weightBold
            implicitWidth: Theme.fontSm * 2
            tooltip: Keyboard.layoutName + " · keyboard layouts"
            popover: "keyboard"
        }

        // ── audio ───────────────────────────────────────────────────────────
        Glyph {
            id: speaker
            label: "Audio"
            handlesWheel: true
            glyph: Audio.volumeIcon
            color: Audio.muted ? Theme.error : Theme.foreground
            tooltip: Audio.hasSink
                     ? Audio.sinkName + " · " + Math.round(Audio.volume * 100) + "%"
                       + (Audio.muted ? " (muted)" : "")
                     : Theme.compact && Audio.sinks.length > 0 ? "Choose an output device" : "No audio output"
            popover: "audio"
            // Mute stays on the wheel-click, since the popover is one click
            // away and muting from the bar was worth a single gesture.
            onMiddleClicked: Audio.toggleMute()
            onWheelUp: Audio.stepVolume(0.05)
            onWheelDown: Audio.stepVolume(-0.05)
            onRightClicked: screen => Panels.openControl("system", screen)
        }

        // ── microphone (hidden when there is no capture device) ─────────────
        Glyph {
            id: mic
            label: "Microphone"
            available: Audio.hasSource || (Theme.compact && Audio.sources.length > 0)
            glyph: Audio.micIcon
            color: Audio.micMuted ? Theme.error : Theme.foreground
            tooltip: Theme.compact && !Audio.hasSource ? "Choose an input device" : Audio.sourceName + " · " + Math.round(Audio.micVolume * 100) + "%"
                     + (Audio.micMuted ? " (muted)" : "")
            popover: "mic"
            onMiddleClicked: Audio.toggleMicMute()
            onRightClicked: screen => Panels.openControl("system", screen)
        }

        // ── bluetooth (hidden without an adapter) ───────────────────────────
        Glyph {
            id: bluetooth
            label: "Bluetooth"
            available: Bt.available
            glyph: Bt.icon
            color: Bt.enabled ? Theme.foreground : Theme.foregroundDim
            tooltip: "Bluetooth · " + Bt.statusText
            popover: "bluetooth"
            onMiddleClicked: Bt.toggle()
            onRightClicked: screen => Panels.openControl("connectivity", screen)
        }

        // ── keeping awake (hidden unless it is) ─────────────────────────────
        // The whole hazard of an idle inhibitor is forgetting it is on: the
        // screen never sleeps, the battery goes, and nothing said so. It costs
        // one glyph to say so, and nothing at all when it is off.
        Glyph {
            id: awake
            label: "Keep awake"
            available: Idle.inhibited
            glyph: "󰅶"
            color: Theme.warningText
            tooltip: "Keeping awake · nothing will dim, lock or suspend"
            onClicked: Idle.toggle()
        }

        // ── network ─────────────────────────────────────────────────────────
        Glyph {
            id: network
            label: "Network"
            glyph: Net.icon
            color: Net.connected ? (Net.online ? Theme.foreground : Theme.warning) : Theme.error
            tooltip: Net.typeLabel + " · " + Net.connectionName
                     + (Net.connected ? "\n" + Net.interfaceName + "  " + Net.ipv4 : "")
            popover: "network"
            onRightClicked: screen => Panels.openControl("connectivity", screen)
        }

        // ── battery (hidden on desktops/VMs) ────────────────────────────────
        // Wrapped in a Glyph so the charge and the power profile are reachable
        // from it; the icon and the percentage were previously inert.
        Glyph {
            id: power
            label: "Power"
            available: Hw.hasBattery
            popover: "power"
            tooltip: root.battery
                     ? Math.round(root.battery.percentage * 100) + "% · power profile"
                     : "Battery"
            onRightClicked: screen => Panels.openControl("system", screen)

            implicitWidth: batteryRow.implicitWidth
            implicitHeight: 18

        RowLayout {
            id: batteryRow
            anchors.centerIn: parent
            spacing: Theme.spaceXs

            Text {
                text: {
                    if (!root.battery) return "";
                    const p = root.battery.percentage;
                    const charging = root.battery.state === UPowerDeviceState.Charging
                                  || root.battery.state === UPowerDeviceState.FullyCharged;
                    if (charging) return "󰂅";
                    if (p > 0.9) return "󰁹";
                    if (p > 0.7) return "󰂂";
                    if (p > 0.5) return "󰁿";
                    if (p > 0.3) return "󰁽";
                    if (p > 0.15) return "󰁻";
                    return "󰂃";
                }
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontLg
                color: root.battery && root.battery.percentage < 0.15
                       ? Theme.error : Theme.foreground
            }
            Text {
                text: root.battery ? Math.round(root.battery.percentage * 100) + "%" : ""
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Theme.weightBold
                color: Theme.foreground
            }
        }
        }
    }

    // Small inline helper so each indicator is one declaration above.
    component Glyph: Item {
        id: glyphRoot
        property string label: ""
        Accessible.name: label
        property bool available: true
        property bool handlesWheel: false
        visible: available && (!Theme.compact || root.directItems.includes(glyphRoot))
        property string glyph: ""
        property int glyphSize: Theme.fontLg
        property int glyphWeight: Font.Normal
        property color color: Theme.foreground
        property string tooltip: ""
        // Panel name of this indicator's popover, "" for one without.
        property string popover: ""

        signal clicked()
        signal rightClicked(var screen)
        signal middleClicked()
        signal wheelUp()
        signal wheelDown()

        // Screen x of this glyph's centre. The bar spans the full width and its
        // window origin is 0, so a point in window coordinates is already a
        // point on screen — and asking the item where it actually is keeps the
        // popover under it however many neighbours are hidden.
        //
        // A function, not a bound property: mapToItem is a call QML cannot track
        // dependencies for, so as a binding it evaluated once at creation —
        // before the layout had placed anything — and every popover opened at
        // x = 0, against the left edge of the screen.
        function centreX() {
            return glyphRoot.mapToItem(null, glyphRoot.width / 2, 0).x;
        }

        function activate(button, anchorX, screen) {
            if (button === Qt.RightButton) rightClicked(screen);
            else if (button === Qt.MiddleButton) middleClicked();
            else if (popover !== "") Panels.togglePopover(popover, anchorX, screen);
            else clicked();
        }

        readonly property bool popoverOpen: popover !== "" && Panels.isOpen(popover)

        implicitWidth: 18
        implicitHeight: 18
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight

        Text {
            anchors.centerIn: parent
            text: glyphRoot.glyph
            font.family: Theme.fontFamily
            font.pixelSize: glyphRoot.glyphSize
            font.weight: glyphRoot.glyphWeight
            color: glyphRoot.popoverOpen ? Theme.primary : glyphRoot.color
            opacity: glyphMouse.containsMouse ? 0.65 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
        }

        MouseArea {
            id: glyphMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: mev => glyphRoot.activate(mev.button, glyphRoot.centreX(), root.originScreen)
            onWheel: wev => {
                if (wev.angleDelta.y > 0) glyphRoot.wheelUp();
                else glyphRoot.wheelDown();
            }
        }

        BrixTooltip {
            text: glyphRoot.tooltip
            visible: glyphMouse.containsMouse && glyphRoot.tooltip !== ""
                     && !glyphRoot.popoverOpen
            anchorItem: glyphRoot
        }
    }
}
