import QtQuick
import Quickshell
import qs.Theme

ShellRoot {
    id: root
    function snapshot() {
        console.log("PROFILE " + JSON.stringify({
            layout: Theme.layout || "", compact: Theme.compact, lean: Theme.lean,
            palette: [Theme.family, Theme.mode, String(Theme.surface)],
            metrics: [Theme.barIslandHeight, Theme.barMargin, Theme.barExclusive, Theme.barGap,
                      Theme.controlCenterWidth, Theme.spaceXs, Theme.spaceSm, Theme.spaceMd,
                      Theme.spaceLg, Theme.spaceXl, Theme.radiusXs, Theme.radiusSm, Theme.radiusMd,
                      Theme.radiusLg, Theme.shadowSm, Theme.shadowMd, Theme.shadowLg],
            type: [Theme.fontFamily, Theme.fontMono, Theme.fontXs, Theme.fontSm, Theme.fontMd,
                   Theme.fontLg, Theme.fontXl, Theme.fontDisplay, Theme.border, Theme.borderThick]
        }));
    }
    Timer {
        running: true
        interval: 60
        onTriggered: {
            root.snapshot();
            for (const choice of JSON.parse(Quickshell.env("LAYOUT_CHOICES"))) {
                if (typeof Theme.setLayout === "function") Theme.setLayout(choice);
                root.snapshot();
            }
            finish.start();
        }
    }
    Timer { id: finish; interval: 150; onTriggered: Qt.quit() }
}
