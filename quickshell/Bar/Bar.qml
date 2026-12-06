// ─────────────────────────────────────────────────────────────────────────────
//  The bar.
//
//  Three floating "islands" rather than one continuous strip — this is the most
//  recognisable part of the Neobrix layout. Each island is a BrixCard, so the
//  chunky outline and hard offset shadow come from the design system for free.
//
//  Left   : launcher · active window
//  Center : workspaces  (+ media island beside it while something is playing)
//  Right  : tray · indicators · clock  |  notifications
// ─────────────────────────────────────────────────────────────────────────────

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Theme
import qs.Components
import qs.Services
import "BarLayout.js" as BarLayout

PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barExclusive
    exclusiveZone: Theme.barExclusive
    color: "transparent"
    WlrLayershell.namespace: "neobrix-bar"
    WlrLayershell.layer: WlrLayer.Top

    readonly property var hyprMonitor: Hyprland.monitorFor(bar.screen)
    // Both side islands constrain a centred row. Extra indicators or tray
    // items must not leave the media controls underneath the right island.
    readonly property real centerAvailableWidth: Math.max(0, bar.width - 2 * (
        Math.max(leftIsland.width, rightIslands.implicitWidth) + Theme.barMargin + Theme.barGap))

    readonly property var originScreen: Theme.compact ? bar.screen : null
    readonly property int islandPadding: Theme.compact && bar.width < 480 ? Theme.spaceXs : Theme.spaceMd
    readonly property int titleMinimum: activeTitle.hasWindow ? 20 : 0
    readonly property int launcherWidth: launcher.implicitWidth + islandPadding * 2
    readonly property int leftMinimum: launcherWidth + (titleMinimum ? titleDecoration + titleMinimum : 0)
    readonly property int titleDecoration: Theme.border + Theme.spaceSm * 2
    readonly property var budget: Theme.compact ? BarLayout.fit({
        width: bar.width - 2 * Theme.barMargin, gap: Theme.barGap,
        leftMinimum: leftMinimum, title: Math.max(0, launcherWidth + activeTitle.naturalWidth + titleDecoration - leftMinimum),
        workspace: workspaces.implicitWidth + islandPadding * 2,
        media: Media.available ? media.implicitWidth : 0,
        rightMinimum: clock.implicitWidth + islandPadding * 2 + Theme.barGap + Theme.barIslandHeight,
        statusWidths: indicators.availableItems.map(item => item.implicitWidth).concat([bell.implicitWidth]),
        statusGap: Theme.spaceSm, trayCount: tray.items.length, trayWidth: tray.itemWidth,
        trayGap: Theme.spaceXs, trayDecoration: Theme.border + Theme.spaceSm * 2,
        overflowWidth: more.implicitWidth
    }) : null
    readonly property var overflowTray: budget ? tray.items.slice(budget.trayCount) : []
    readonly property var overflowStatus: budget ? indicators.availableItems.concat([bell]).slice(budget.statusCount) : []
    readonly property bool hasOverflow: overflowTray.length + overflowStatus.length > 0
    Component.onDestruction: if (Panels.overflowOwner === bar) Panels.close()
    onHasOverflowChanged: if (!hasOverflow && Panels.overflowOwner === bar) Panels.close()

    // ── left island ─────────────────────────────────────────────────────────
    BrixCard {
        id: leftIsland
        anchors.left: parent.left
        anchors.leftMargin: Theme.barMargin
        anchors.top: parent.top
        anchors.topMargin: Theme.barMargin
        height: Theme.barIslandHeight
        width: bar.budget ? bar.budget.leftWidth : leftRow.implicitWidth + Theme.spaceMd * 2
        radius: Theme.radiusMd
        color: Theme.surfaceAlt
        shadowOffset: Theme.shadowMd

        RowLayout {
            id: leftRow
            anchors.centerIn: parent
            spacing: Theme.spaceSm

            // Launcher / distro button — the accent-filled anchor of the bar.
            BrixIconButton {
                id: launcher
                Accessible.name: "Applications"
                icon: "󰀻"
                size: Theme.compact ? 26 : Theme.barIslandHeight - Theme.spaceSm * 2
                verticalInset: Theme.compact ? Math.max(0, (size - Theme.barIslandHeight) / 2 + Theme.border) : 0
                iconSize: Theme.compact ? 14 : Math.round(size * 0.55)
                radius: Theme.radiusSm
                // No nested shadow: it would be clipped by the island's border.
                shadowOffset: 0
                accent: Theme.primary
                active: Panels.isOpen("launcher")
                activeAccent: Theme.primary
                tooltip: "Applications  ·  Super"
                onClicked: Panels.toggle("launcher", bar.originScreen)
                onRightClicked: Panels.toggle("session", bar.originScreen)
            }

            Rectangle {
                visible: activeTitle.visible
                Layout.preferredWidth: Theme.border
                Layout.preferredHeight: 14
                color: Theme.outline
                opacity: 0.28
            }

            ActiveWindow {
                id: activeTitle
                visible: !bar.budget || bar.budget.leftWidth > bar.launcherWidth + bar.titleDecoration
                Layout.preferredWidth: bar.budget ? Math.max(0, bar.budget.leftWidth - bar.launcherWidth - bar.titleDecoration) : implicitWidth
                maxWidth: Math.max(120, bar.width * 0.22)
            }
        }
    }

    // ── center: workspaces (+ media) ────────────────────────────────────────
    RowLayout {
        id: centerRow
        // Keep the row at its natural width throughout live profile changes.
        x: {
            const centered = Math.round((bar.width - width) / 2);
            if (!bar.budget) return centered;
            return Math.max(leftIsland.x + leftIsland.width + Theme.barGap,
                            Math.min(centered, rightIslands.x - Theme.barGap - width));
        }
        anchors.top: parent.top
        anchors.topMargin: Theme.barMargin
        spacing: Theme.barGap

        BrixCard {
            Layout.preferredHeight: Theme.barIslandHeight
            Layout.preferredWidth: bar.budget ? bar.budget.workspaceWidth : workspaces.implicitWidth + Theme.spaceMd * 2
            radius: Theme.radiusMd
            color: Theme.surfaceAlt
            shadowOffset: Theme.shadowMd

            Workspaces {
                id: workspaces
                anchors.centerIn: parent
                width: Theme.compact ? Math.max(0, parent.width - bar.islandPadding * 2) : implicitWidth
                monitor: bar.hyprMonitor
            }
        }

        MediaPill {
            id: media
            originScreen: bar.originScreen
            visible: bar.budget ? bar.budget.mediaVisible : Media.available && implicitWidth + Theme.barGap
                     + workspaces.implicitWidth + Theme.spaceMd * 2 <= bar.centerAvailableWidth
            Layout.preferredHeight: Theme.barIslandHeight
            Layout.preferredWidth: visible ? implicitWidth : 0
            maxTitleWidth: Math.max(80, bar.width * 0.14)
        }
    }

    // ── right islands ───────────────────────────────────────────────────────
    RowLayout {
        id: rightIslands
        anchors.right: parent.right
        anchors.rightMargin: Theme.barMargin
        anchors.top: parent.top
        anchors.topMargin: Theme.barMargin
        spacing: Theme.barGap

        BrixCard {
            Layout.preferredHeight: Theme.barIslandHeight
            Layout.preferredWidth: rightRow.implicitWidth + bar.islandPadding * 2
            radius: Theme.radiusMd
            color: Theme.surfaceAlt
            shadowOffset: Theme.shadowMd

            RowLayout {
                id: rightRow
                anchors.centerIn: parent
                spacing: Theme.compact ? Theme.spaceSm : Theme.spaceMd

                Tray {
                    id: tray
                    directCount: bar.budget ? bar.budget.trayCount : items.length
                    Layout.preferredWidth: hasItems ? implicitWidth : 0
                }

                Rectangle {
                    visible: tray.hasItems
                    Layout.preferredWidth: visible ? Theme.border : 0
                    Layout.preferredHeight: 14
                    color: Theme.outline
                    opacity: 0.28
                }

                Indicators {
                    id: indicators
                    directCount: bar.budget ? bar.budget.statusCount : availableItems.length
                    originScreen: bar.originScreen
                    visible: !bar.budget || (availableItems.length > 0 && directCount > 0)
                    Layout.preferredWidth: implicitWidth
                }

                // The bell lives in the segment with the other indicators now:
                // each of them opens its own control, so the island at the end
                // is free for the one button that still opens a whole panel.
                NotifButton {
                    id: bell
                    originScreen: bar.originScreen
                    visible: !bar.budget || bar.budget.statusCount > indicators.availableItems.length
                    Layout.preferredWidth: implicitWidth
                }
                BrixIconButton {
                    id: more
                    visible: bar.hasOverflow
                    size: 24
                    verticalInset: Math.max(0, (size - Theme.barIslandHeight) / 2 + Theme.border)
                    radius: Theme.radiusXs
                    shadowOffset: 0
                    icon: "󰇙"
                    iconSize: Theme.fontMd
                    Accessible.name: "More bar items"
                    tooltip: Accessible.name
                    onClicked: Panels.toggleBarOverflow(bar, mapToItem(null, width / 2, 0).x)
                }

                // Clock pill — the lavender chip from the Neobrix previews.
                ClockPill { id: clock; originScreen: bar.originScreen }
            }
        }

        // Separate island, accent-filled as in the reference.
        BrixCard {
            id: controlIsland
            Layout.preferredHeight: Theme.barIslandHeight
            Layout.preferredWidth: Theme.barIslandHeight
            radius: Theme.radiusMd
            color: Panels.isOpen("control") ? Theme.controlActiveAccent : Theme.controlAccent
            shadowOffset: Theme.shadowMd

            ControlButton {
                originScreen: bar.originScreen
                anchors.centerIn: parent
                accent: controlIsland.color
            }
        }
    }
}
