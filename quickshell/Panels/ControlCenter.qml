// The panel owns the sampling subscriptions across tab and layout changes.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell
import qs.Theme
import qs.Components
import qs.Services

BrixPopup {
    id: root

    panel: "control"
    alignment: "center"
    suspended: systemView.pickingAvatar
    readonly property int availableWidth: Theme.compact && width > 0 ? width
        : screen ? screen.width : Theme.controlCenterWidth
    readonly property int availableHeight: Theme.compact && height > 0 ? height
        : screen ? screen.height : 520 + Theme.barExclusive * 2
    contentWidth: Math.max(1, Math.min(Theme.controlCenterWidth, availableWidth - 40))
    // Keep the frame stable while switching tabs; long content scrolls inside it.
    contentHeight: Math.max(1, Math.min(availableHeight - Theme.barExclusive * 2, 520))

    onPanelOpened: {
        SysInfo.subscribe();
        Media.subscribePosition();
        Rec.subscribe();
        Notifs.subscribe();
        SysInfo.refreshPackages();
        SysInfo.requestGpuMemory();
        Idle.refresh();
    }
    onPanelClosed: {
        SysInfo.unsubscribe();
        Media.unsubscribePosition();
        Rec.unsubscribe();
        Notifs.unsubscribe();
    }

    BrixCard {
        anchors.fill: parent
        radius: Theme.radiusLg
        color: Theme.surfaceAlt
        shadowOffset: Theme.shadowLg

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spaceMd
            spacing: Theme.spaceMd

            Item {
                Layout.fillWidth: true
                implicitHeight: Math.max(tabs.implicitHeight, tools.implicitHeight)

                Flow {
                    id: tabs
                    anchors.left: parent.left
                    anchors.right: tools.left
                    anchors.rightMargin: Theme.spaceSm
                    spacing: Theme.spaceSm
                    ControlTabs {}
                }
                ControlTools {
                    id: tools
                    anchors.right: parent.right
                }
            }

            Flickable {
                id: page
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                readonly property bool fit: Panels.controlTab === "system" || Panels.controlTab === "other"
                readonly property real naturalHeight: Theme.shadowSm + (Panels.controlTab === "system"
                    ? systemView.implicitHeight : other.implicitHeight)
                contentWidth: width
                contentHeight: Theme.compact ? Math.max(height, fit ? naturalHeight : rich.implicitHeight) : height
                clip: Theme.compact
                interactive: Theme.compact && contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                Controls.ScrollBar.vertical: Controls.ScrollBar {
                    policy: page.interactive ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
                }

                Connections {
                    target: Panels
                    function onControlTabChanged() { page.contentY = 0; }
                }

                SystemTab {
                    id: systemView
                    visible: Panels.controlTab === "system"
                    active: root.open && visible
                    width: page.width - (Theme.compact ? Theme.shadowSm : 0)
                    height: Theme.compact ? Math.max(page.height, implicitHeight) : page.height
                }

                OtherTab {
                    id: other
                    visible: Panels.controlTab === "other"
                    width: page.width - (Theme.compact ? Theme.shadowSm : 0)
                    height: Theme.compact ? implicitHeight : page.height
                }

                Item {
                    id: rich
                    width: page.width
                    height: Theme.compact ? Math.max(page.height, implicitHeight) : page.height
                    // Individual lists keep their own scroll positions. The
                    // outer viewport scrolls only when the page itself cannot fit.
                    implicitHeight: Panels.controlTab === "displays" ? displays.implicitHeight
                        : Panels.controlTab === "connectivity" ? connectivity.implicitHeight
                        : Panels.controlTab === "ai" ? ai.implicitHeight : 0

                    ConnectivityTab {
                        id: connectivity
                        anchors.fill: parent
                        visible: Panels.controlTab === "connectivity"
                        active: root.open && visible
                    }
                    DisplaysTab {
                        id: displays
                        anchors.fill: parent
                        visible: Panels.controlTab === "displays"
                        active: root.open && visible
                    }
                    AiTab {
                        id: ai
                        anchors.fill: parent
                        visible: Panels.controlTab === "ai"
                        active: root.open && visible
                    }
                    NotificationCenter {
                        anchors.fill: parent
                        visible: Panels.controlTab === "notifications"
                    }
                }
            }
        }
    }
}
