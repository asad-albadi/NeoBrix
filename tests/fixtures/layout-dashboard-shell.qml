import QtQuick
import QtTest
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import qs.Theme
import qs.Panels
import qs.Services

ShellRoot {
    id: shell
    readonly property string profile: Quickshell.env("PROFILE_NAME")
    FileView { id: marker; path: Quickshell.env("HOME") + "/reloading"; blockLoading: true; blockWrites: true; printErrors: false }
    ControlCenter {
        id: center
        implicitWidth: Number(Quickshell.env("VIEWPORT"))
        implicitHeight: 620
    }
    Loader {
        id: runner
        active: false
        sourceComponent: TestCase {
            when: false

            function check(v, msg) { if (!v) throw new Error(msg); }
            function find(item, pred) {
                if (!item.visible) return null;
                if (pred(item)) return item;
                for (const child of item.children || []) {
                    const match = find(child, pred);
                    if (match) return match;
                }
                return null;
            }
            function lookup(pred) { return find(center.contentItem, pred); }
            function named(name) {
                const item = lookup(i => i.Accessible.name === name);
                check(item, "Missing accessible control " + name);
                return item;
            }
            function visibleCenter(item) {
                // Scroll content into view using the same bounds as the user.
                for (let p = item.parent; p; p = p.parent) {
                    if (p.contentY !== undefined && p.contentHeight > p.height) {
                        const y = item.mapToItem(p.contentItem, 0, 0).y;
                        p.contentY = Math.max(0, Math.min(p.contentHeight - p.height, y + item.height/2 - p.height/2));
                    }
                }
                wait(25);
                const point = item.mapToItem(center.contentItem, item.width/2, item.height/2);
                check(point.x >= 0 && point.x <= center.width && point.y >= 0 && point.y <= center.height,
                      "Control outside viewport " + item + " " + point);
                return point;
            }
            function click(item) {
                const point = visibleCenter(item);
                mouseClick(center.contentItem, point.x, point.y);
                wait(40);
            }
            function press(name) { click(named(name)); }
            function open() { Panels.open("control"); wait(175); }
            function pick(select, idx) {
                const text = select.labelOf(select.options[idx]);
                click(select);
                check(select.open, "Selector did not open for " + text + " in " + Theme.layout);
                const entry = find(select.Controls.Overlay.overlay, i => i.text === text && i.parent && i.parent.modelData !== undefined);
                check(entry, "Missing selector option " + text);
                click(entry);
                check(!select.open, "Selector did not close");
            }
            function bounds(item, frame, minX, maxX, minY, maxY) {
                if (!item.visible) return;
                if (item.contentItem && item.contentWidth !== undefined && item.contentHeight !== undefined) {
                    const content = item.contentItem;
                    bounds(content, content, 0, item.contentWidth, 0, item.contentHeight);
                    return;
                }
                const card = item.outlined !== undefined && item.shadowOffset !== undefined;
                const label = item.font !== undefined && item.text !== undefined;
                if (card || label || item.clicked !== undefined || item.options !== undefined) {
                    const p = item.mapToItem(frame, 0, 0);
                    check(p.x >= minX - 1 && p.x + item.width <= maxX + 1 &&
                          p.y >= minY - 1 && p.y + item.height <= maxY + 1,
                          "Out of bounds: " + (item.text || item.Accessible.name || item) + " at "
                          + [p.x, p.y, item.width, item.height] + " within " + [maxX, maxY]);
                }
                if (card) {
                    frame = item;
                    minX = minY = 0;
                    maxX = item.width;
                    maxY = item.height;
                }
                for (const child of item.children || []) bounds(child, frame, minX, maxX, minY, maxY);
            }
            function checkGeometry() {
                bounds(center.contentItem, center.contentItem, 0, center.width, 0, center.height);
            }
            function sliderFor(name, current) {
                const slider = named(name);
                click(slider);
                check(Math.abs(current() - .5) < .08, name + " did not forward position: " + current());
            }
            function checkNavigation() {
                open();
                check(center.contentWidth <= center.width && center.contentHeight <= center.height, "unbounded window");
                const frameWidth = center.contentWidth;
                if (center.width >= 900)
                    check(frameWidth === 840 && center.contentHeight === 520, "Expected the Classic 840 x 520 frame");
                for (const name of ["System", "Connectivity", "Displays", "AI", "Notifications", "Other"])
                    check(named(name).text === name.toUpperCase(), "Missing Classic tab label " + name);
                const frameHeight = center.contentHeight;
                function stableFrame(tab) {
                    check(center.contentWidth === frameWidth && center.contentHeight === frameHeight,
                          "Tab changed the Control Center frame: " + tab + " "
                          + [frameWidth, frameHeight] + " -> " + [center.contentWidth, center.contentHeight]);
                }
                press("Other");
                stableFrame("Other");
                const selector = lookup(i => i.options && i.options.some(o => o.value === "compact"));
                check(selector, "Missing layout selector");
                check(selector.options.map(o => o.label).join("|") === "Classic NeoBrix|Compact|Lean", "Layout choices");
                const earlier = SysInfo.subscriptions;
                if (center.width >= 900) {
                    pick(selector, 0);
                    check(Theme.layout === "classic", "Classic selector");
                }
                pick(selector, shell.profile === "lean" ? 1 : 2);
                pick(selector, shell.profile === "lean" ? 2 : 1);
                check(Theme.layout === shell.profile && earlier === 1 && SysInfo.subscriptions === 1
                      && Media.subscriptions === 1 && Rec.subscriptions === 1 && Notifs.subscriptions === 1,
                      "Profile change duplicated subscriptions");
                for (const tab of ["Displays", "AI", "Connectivity", "Notifications", "System"]) {
                    press(tab);
                    check(Panels.controlTab === tab.toLowerCase(), "Tab did not switch to " + tab);
                    stableFrame(tab);
                    checkGeometry();
                    if (tab === "Connectivity" && center.width === 320) {
                        const wifi = lookup(i => i.text === "WI-FI");
                        const bt = lookup(i => i.text === "BLUETOOTH");
                        check(wifi && bt && bt.mapToItem(wifi, 0, 0).y > 100, "Radio lists need room for actions");
                    }
                }
                check(Notifs.read, "Notifications were not marked read");
            }

            function checkFonts() {
                function size(item, pixels, role) {
                    check(item && item.font.pixelSize === pixels,
                          role + " should render at " + pixels + "px, got " + (item ? item.font.pixelSize : "no text"));
                }
                const clockRow = named("Calendar").parent;
                size(find(clockRow, i => i.font && /^\d{1,2} : \d{2}$/.test(i.text || "")), 30, "Clock digits");
                size(find(clockRow, i => i.font && /^(AM|PM)$/.test(i.text || "")), 10, "Clock suffix");
                size(lookup(i => i.font && i.text === SysInfo.username + "@" + SysInfo.hostname), 9, "User and host");
                size(lookup(i => i.font && i.text === "UP " + SysInfo.uptimeText), 9, "Uptime");
                size(find(named("Clipboard"), i => i.font && i.text === "Clipboard"), 10, "Quick action label");
            }

            function checkLiteralTitle() {
                const previous = Media.title;
                Media.title = "<b>live</b> &amp; unreleased";
                try {
                    const label = lookup(i => i.text === Media.title);
                    check(label && label.textFormat === Text.PlainText, "Media title interpreted as markup");
                } finally { Media.title = previous; }
            }

            function checkOutputRecovery() {
                const originalSinks = Audio.sinks;
                Audio.hasSink = false; Audio.hasSource = false;
                try {
                    for (const [count, backlight] of [[1, false], [1, true], [2, false]]) {
                        Hw.hasBacklight = backlight;
                        Audio.sinks = originalSinks.slice(-count);
                        Audio.sink = null;
                        wait(50);
                        check(!lookup(i => i.Accessible.name === "Speaker volume"), "Missing default must hide speaker slider");
                        check(!lookup(i => String(i.text).startsWith("No audio devices")), "Outputs are still available");
                        click(lookup(i => i.clicked !== undefined && i.text === "USB headset"));
                        check(Audio.sink.description === "USB headset", "Could not select an enumerated output");
                    }
                } finally {
                    Audio.sinks = originalSinks; Audio.hasSink = true; Audio.sink = Audio.sinks[0];
                    Audio.hasSource = true; Hw.hasBacklight = true;
                    wait(50);
                }
            }

            function checkClassicPositions() {
                const actions = lookup(i => i.text === "QUICK ACTIONS");
                const levels = lookup(i => i.text === "LEVELS");
                const specs = lookup(i => i.text === "SYSTEM SPECS");
                const resources = lookup(i => i.text === "RESOURCES");
                check(actions && levels && specs && resources, "Missing Classic System cards");
                const origin = i => i.mapToItem(center.contentItem, 0, 0);
                const left = origin(actions), middle = origin(levels), right = origin(specs);
                const meters = origin(resources);
                if (center.width >= 900) {
                    check(left.x + 120 < middle.x && middle.x + 120 < right.x,
                          "Classic column positions changed: " + [left, middle, right]);
                    check(Math.abs(meters.x - right.x) <= 2 && meters.y > right.y,
                          "Resources should be below specs");
                    check(origin(named("Close")).x > origin(named("Other")).x + 100,
                          "Header controls should stay on the right");
                } else {
                    check(left.y < middle.y && middle.y < right.y && right.y < meters.y,
                          "Narrow view must stack the Classic groups in order");
                }
                const gpu = lookup(i => String(i.text).includes("GPU · 4 GB"));
                check(gpu, "GPU memory details missing");
                visibleCenter(gpu);
                checkGeometry();
                check(lookup(i => String(i.text).includes("20 AUR")), "Missing package-source counts");
            }

            function checkLevelsAndMedia() {
                press("Mute speaker");
                press("Mute microphone");
                check(Audio.muted && Audio.micMuted, "Mute controls");
                sliderFor("Speaker volume", () => Audio.volume);
                sliderFor("Microphone volume", () => Audio.micVolume);
                sliderFor("Brightness", () => Backlight.value);
                sliderFor("Seek", () => Media.progress);
                press("Next");
                check(Media.track === 1, "Next");
                press("Previous");
                press("Play");
                check(Media.track === 0 && Media.playing, "Previous and play");
                const output = lookup(i => i.clicked !== undefined && i.text === Audio.sinkName);
                const outputPoint = visibleCenter(output);
                mouseMove(center.contentItem, outputPoint.x, outputPoint.y);
                wait(120);
                check(find(output.Window.contentItem, i => i.Accessible.role === Accessible.ToolTip
                           && i.Accessible.name === Audio.sinkName && i.width <= center.width),
                      "Truncated output selector needs its complete name");
                click(lookup(i => i.clicked !== undefined && i.text === "USB headset"));
                click(lookup(i => i.clicked !== undefined && i.text === "MPV"));
                check(Audio.sink.description === "USB headset" && Media.active.identity === "MPV", "Device/player picker");
            }

            function checkQuickActions() {
                for (const name of ["Clipboard", "Screenshot", "Record screen", "Keep awake", "Wallpaper", "Lock", "Reload shell"])
                    check(find(named(name), i => i.font && i.text === name), "Quick action label " + name);
                press("Record screen");
                check(Rec.recording && named("Stop recording"), "Recording state");
                press("Stop recording");
                press("Keep awake");
                check(Idle.inhibited && named("Keeping awake"), "Inhibitor state");
                press("Wallpaper");
                press("Calendar");
                check(Panels.current === "calendar", "Calendar");
                open();
                press("Clipboard");
                check(Panels.current === "clipboard", "Clipboard");
                open();
                press("Screenshot");
                check(!center.open, "Screenshot must dismiss");
                open();
                press("Lock");
                check(Session.locked && !center.open, "Lock");
                open();
            }

            function checkHardwareAbsenceAndEscape() {
                Audio.hasSink = false; Audio.hasSource = false; Hw.hasBacklight = false;
                Audio.sink = null; Audio.sinks = [];
                Media.available = false; Net.connected = false; Hw.hasTemperature = false;
                SysInfo.swapUsage = 0;
                wait(2700);
                for (const name of ["LEVELS", "TEMP", "NET", "SWAP"])
                    check(!lookup(i => i.text === name), "Absent hardware still shown: " + name);
                check(!lookup(i => i.Accessible.name === "Next"), "Absent media still visible");
                keyClick(Qt.Key_Escape);
                check(!center.open && SysInfo.subscriptions === 0 && Media.subscriptions === 0, "Escape or subscriptions");
            }

            function reloadFixture() {
                open();
                const reloadButton = named("Reload shell");
                marker.setText("clicked");
                const point = visibleCenter(reloadButton);
                mouseClick(center.contentItem, point.x, point.y);
            }

            function exercise() {
                try {
                    checkNavigation();
                    const failures = [];
                    for (const checkCase of [checkFonts, checkLiteralTitle, checkOutputRecovery]) {
                        try { checkCase(); } catch (error) { failures.push(String(error)); }
                    }
                    check(failures.length === 0, failures.join(" | "));
                    checkClassicPositions();
                    checkLevelsAndMedia();
                    checkQuickActions();
                    checkHardwareAbsenceAndEscape();
                    reloadFixture();
                } catch (error) {
                    console.log("DASHBOARD_FAIL " + error);
                    Qt.quit();
                }
            }
        }
    }
    Timer {
        interval: 120
        running: true
        onTriggered: {
            if (marker.text().trim() === "clicked") {
                console.log(Theme.layout === shell.profile ? "DASHBOARD_PASS" : "DASHBOARD_FAIL profile lost on reload");
                Qt.quit();
            } else {
                runner.active = true;
                runner.item.exercise();
            }
        }
    }
    Timer { interval: 14000; running: true; onTriggered: { console.log("DASHBOARD_FAIL reload timed out"); Qt.quit(); } }
}
