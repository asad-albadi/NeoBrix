import QtQuick
import QtTest
import Quickshell
import qs.Theme
import qs.Bar
import qs.Panels
import qs.Launcher
import qs.Services

ShellRoot {
    id: shell
    Bar { id: bar; modelData: Quickshell.screens.find(s => s.name === "Narrow"); implicitWidth: 320 }
    Bar { id: wide; modelData: Quickshell.screens.find(s => s.name === "Wide"); implicitWidth: 1920 }
    BarOverflow { id: overflow; implicitWidth: 320; implicitHeight: 580 }
    Launcher { id: launcher; implicitWidth: 320; implicitHeight: 400 }
    NetPopover { id: net; implicitWidth: 320; implicitHeight: 400 }
    AudioPopover { id: audioPopup; implicitWidth: 320; implicitHeight: 400 }
    MicPopover { id: micPopup; implicitWidth: 320; implicitHeight: 400 }
    property var closingScreen: null
    property bool movedDuringClose: false
    Connections {
        target: net
        function onScreenChanged() {
            if (shell.closingScreen && net.visible && !net.open && net.screen !== shell.closingScreen)
                shell.movedDuringClose = true;
        }
    }
    CalendarPanel { id: calendar; implicitWidth: 320; implicitHeight: 400 }
    WorkspacePreview { id: preview; anchorTarget: bar.contentItem; windows: Array(8).fill(null) }
    QtObject {
        id: trayItem
        property string title: "A long tray name ".repeat(16)
        property string tooltipTitle: title
        property string icon: ""
        property bool onlyMenu: false
        property bool hasMenu: true
        property var menu: null
        property int primary: 0
        property int secondary: 0
        function activate() { primary++; }
        function secondaryActivate() { secondary++; }
    }
    Loader {
        id: runner
        active: false
        sourceComponent: TestCase {
            when: false
            function check(test, message) { if (!test) throw Error(message); }
            function find(item, pred) {
                if (!item.visible) return null;
                if (pred(item)) return item;
                for (const child of item.children || []) {
                    const match = find(child, pred);
                    if (match) return match;
                }
                return null;
            }
            function named(win, value) {
                const item = find(win.contentItem, i => i.Accessible.name === value);
                check(item, "Missing " + value);
                return item;
            }
            function click(win, item, button = Qt.LeftButton) {
                for (let p = item.parent; p; p = p.parent) {
                    if (p.contentY !== undefined && p.contentHeight > p.height) {
                        const y = item.mapToItem(p.contentItem, 0, 0).y;
                        p.contentY = Math.max(0, Math.min(p.contentHeight - p.height, y - p.height/2));
                    }
                }
                wait(20);
                const xy = item.mapToItem(win.contentItem,item.width/2,item.height/2);
                check(xy.x >= 0 && xy.x <= win.width && xy.y >= 0 && xy.y <= win.height, "Outside " + item);
                mouseClick(win.contentItem,xy.x,xy.y,button);
                wait(35);
            }
            function open() {
                click(bar, named(bar,"More bar items"));
                wait(160);
                check(overflow.open && Panels.originScreen === bar.screen && overflow.screen === bar.screen && bar.screen !== wide.screen, "Overflow screen " + [overflow.open, Panels.originScreen?.name, bar.screen?.name, overflow.screen?.name, wide.screen?.name]);
            }
            function island(win, label) {
                let item = named(win, label);
                while (item.parent !== win.contentItem) item = item.parent;
                return item;
            }
            function checkGeometry() {
                for (const win of [bar, wide]) {
                    const left = island(win, "Applications");
                    const center = island(win, "Workspace 10");
                    const right = island(win, "Calendar");
                    check(left.x >= Theme.barMargin && left.x + left.width + Theme.barGap <= center.x + 1
                          && center.x + center.width + Theme.barGap <= right.x + 1
                          && right.x + right.width <= win.width - Theme.barMargin + 1,
                          "Overlapping islands on " + win.screen.name + " in " + Theme.layout);
                }
                check(launcher.contentWidth < 320 && launcher.contentHeight < 400, "Launcher exceeds narrow viewport");
                check(net.contentWidth < 320 && net.contentHeight + net.edgeMargin <= 400, "Network popover exceeds viewport");
                check(preview.implicitWidth <= 320 && preview.implicitHeight + Theme.barExclusive <= 620,
                      "Workspace preview exceeds narrow output");
            }
            function rows() {
                for (const [label, route] of [["Keyboard","keyboard"],["Audio","audio"],["Microphone","mic"],
                        ["Bluetooth","bluetooth"],["Network","network"],["Power","power"],["Notifications","notifications"]]) {
                    open();
                    const origin = Panels.popoverAnchorX;
                    click(overflow,named(overflow,label));
                    check(Panels.current === route && Panels.originScreen === bar.screen
                          && Panels.popoverAnchorX === origin && origin > 0, "Wrong route " + label);
                }
                open();
                click(overflow,named(overflow,"Audio"),Qt.MiddleButton);
                check(Audio.muted,"Audio mute");
                const speaker = named(overflow,"Audio");
                const previousVolume = Audio.volume;
                mouseWheel(speaker,speaker.width/2,speaker.height/2,0,120);
                check(Audio.volume > previousVolume, "Audio wheel");
                click(overflow,named(overflow,"Microphone"),Qt.MiddleButton);
                check(Audio.micMuted,"Mic mute");
                click(overflow,named(overflow,"Bluetooth"),Qt.MiddleButton);
                check(Bt.enabled,"Bluetooth toggle");
                click(overflow,named(overflow,"Notifications"),Qt.RightButton);
                check(Notifs.doNotDisturb,"DND");
                click(overflow,named(overflow,"Notifications"),Qt.MiddleButton);
                check(Notifs.unreadCount === 0,"Clear history");
                click(overflow,named(overflow,"Network"),Qt.RightButton);
                check(Panels.current === "control" && Panels.controlTab === "connectivity"
                      && Panels.originScreen === bar.screen, "Connectivity control");
                open();
                let tray = named(overflow,trayItem.title);
                check(tray.width < overflow.width, "Long tray row");
                click(overflow,tray);
                click(overflow,tray,Qt.MiddleButton);
                check(trayItem.primary === 1 && trayItem.secondary === 1, "Tray activations");
                click(overflow,tray,Qt.RightButton);
                check(overflow.trayMenu.visible && overflow.trayMenu.anchorTarget === tray, "Tray context menu");
                const last = find(overflow.trayMenu.contentItem, i => i.text === "Command 24");
                check(last, "Missing last tray menu command");
                click(overflow.trayMenu,last);
                check(Fixture.triggered === 24 && !overflow.trayMenu.visible, "Scrolled tray menu command");
                trayItem.onlyMenu = true;
                click(overflow,tray);
                check(overflow.trayMenu.visible && trayItem.primary === 1, "Menu-only tray");
                overflow.trayMenu.close();
                mouseClick(overflow.contentItem,2,overflow.height - 2);
                check(!overflow.open,"Click outside");
                open();
                overflow.contentItem.Window.window.requestActivate();
                wait(25);
                keyClick(Qt.Key_Escape);
                check(!overflow.open,"Escape");
            }
            function checkDevices() {
                Audio.sinks = Array.from({length: 12}, (_, i) => ({nickname: "Sink " + i}));
                Audio.sources = Array.from({length: 12}, (_, i) => ({nickname: "Source " + i}));
                for (const [win, prefix] of [[audioPopup, "Sink"], [micPopup, "Source"]]) {
                    const input = win === micPopup;
                    const selected = () => input ? Audio.source : Audio.sink;
                    const muted = () => input ? Audio.micMuted : Audio.muted;
                    const volume = () => input ? Audio.micVolume : Audio.volume;
                    if (input) Audio.source = Audio.sources[0];
                    else Audio.sink = Audio.sinks[0];
                    Panels.open(win.panel, bar.screen);
                    wait(Theme.durNormal + 30);
                    const first = find(win.contentItem, i => i.text === prefix + " 0");
                    const point = first.mapToItem(win.contentItem, first.width / 2, first.height / 2);
                    for (let step = 0; step < 6; step++) {
                        mouseWheel(win.contentItem, point.x, point.y, 0, -120);
                        wait(120);
                    }
                    const scrolling = find(win.contentItem, item => item.flicking !== undefined);
                    for (let i = 0; scrolling?.moving && i < 30; i++) wait(20);
                    const last = find(win.contentItem, i => i.text === prefix + " 11");
                    check(last, "Last " + prefix + " missing after scrolling");
                    const end = last.mapToItem(win.contentItem, last.width / 2, last.height / 2);
                    check(end.y + last.height / 2 <= win.edgeMargin + win.contentHeight && end.y < win.height,
                          prefix + " 11 outside popup after wheel scrolling at " + end.y);
                    mouseClick(win.contentItem, end.x, end.y);
                    wait(35);
                    check(selected()?.nickname === prefix + " 11", "Could not pick " + prefix + " 11");
                    const mute = find(win.contentItem, i => i.tooltip === "Mute" || i.tooltip === "Unmute");
                    const before = muted();
                    click(win, mute);
                    check(muted() !== before, "Mute unreachable after scrolling");
                    const slider = find(win.contentItem, i => i.trackHeight !== undefined && i.moved !== undefined);
                    click(win, slider);
                    check(Math.abs(volume() - 0.5) < .05, "Volume unreachable after scrolling");
                    Panels.close();
                }
            }
            function checkRecovery() {
                Audio.sinks = [{nickname: "Only speaker"}];
                Audio.sources = [{nickname: "Only microphone"}];
                Audio.hasSink = false; Audio.sink = null;
                Audio.hasSource = false; Audio.source = null;
                for (const [win, route, name] of [[audioPopup, "Audio", "Only speaker"], [micPopup, "Microphone", "Only microphone"]]) {
                    click(wide, named(wide, route));
                    wait(Theme.durNormal + 30);
                    check(win.open, route + " route did not open");
                    const prompt = win === micPopup ? "Choose an input device" : "Choose an output device";
                    check(find(win.contentItem, i => i.text === prompt), "Missing recovery prompt for " + route);
                    const choice = find(win.contentItem, i => i.text === name);
                    check(choice, "Missing " + name + " choice");
                    check(!find(win.contentItem, i => i.enabled && (i.tooltip === "Mute" || i.moved !== undefined)),
                          "Missing default left active level controls in " + route);
                    click(win, choice);
                    check((win === micPopup ? Audio.source : Audio.sink)?.nickname === name, "Cannot select " + name);
                    Panels.close();
                }
            }

            function checkDeviceHints() {
                const prefix = "Identical device prefix ".repeat(5);
                const names = [prefix + "Studio A", prefix + "Studio B"];
                Audio.sinks = names.map(nickname => ({nickname}));
                Audio.sources = names.map(nickname => ({nickname}));
                for (const win of [audioPopup, micPopup]) {
                    const input = win === micPopup;
                    if (input) Audio.source = null; else Audio.sink = null;
                    Panels.open(win.panel, bar.screen);
                    wait(Theme.durNormal + 30);
                    const labels = names.map(name => find(win.contentItem, i => i.text === name));
                    const points = labels.map(label => label.mapToItem(win.contentItem, label.width / 2, label.height / 2));
                    let hint;
                    for (const index of [1, 0]) {
                        const p = points[index];
                        check(labels[index].truncated, "Device fixture needs truncated labels");
                        mouseMove(win.contentItem, p.x, p.y);
                        wait(80);
                        hint = find(win.contentItem.Window.contentItem, i => i.Accessible.role === Accessible.ToolTip
                                    && i.Accessible.name === names[index]);
                        check(hint && find(hint, i => i.text === names[index] && i.textFormat === Text.PlainText
                                          && !i.truncated), "Full device name missing before selection");
                        check(!(input ? Audio.source : Audio.sink), "Hover selected the device");
                    }
                    const next = points[1], local = hint.mapFromItem(win.contentItem, next.x, next.y);
                    check(hint.contains(local), "Fixture hint must cover second device");
                    mousePress(win.contentItem, next.x, next.y);
                    mouseRelease(win.contentItem, next.x, next.y);
                    wait(35);
                    check((input ? Audio.source : Audio.sink)?.nickname === names[1], "Device hint intercepted click");
                    Panels.close();
                }
            }

            function checkTrayDismissal() {
                Fixture.tray = [trayItem];
                trayItem.menu = trayItem;
                wait(80);
                const tray = find(bar.contentItem, item => item.itemWidth !== undefined && item.directCount !== undefined);
                const entry = find(tray, item => item.modelData === trayItem);
                const menu = Array.from(tray.data).find(item => item.openAt !== undefined);
                check(entry && menu, "Direct tray entry or menu missing");
                menu.openAt(entry, trayItem);
                wait(40);
                check(menu.visible && menu.trayItem === trayItem && menu.menuHandle === trayItem, "Direct menu did not open");
                Theme.setLayout("compact");
                wait(120);
                check(!menu.visible && !menu.anchorTarget, "Direct tray menu remains mapped");
                check(!menu.trayItem && !menu.menuHandle, "Dismissed tray menu retained its item or handle");
            }

            function checkScreens() {
                Panels.open("network");
                wait(35);
                const normal = net.screen;
                Panels.close();
                wait(Theme.durNormal + 30);
                check(normal !== bar.screen, "Fixture needs two distinct outputs");
                Panels.open("network", bar.screen);
                wait(25);
                check(net.open && net.screen === bar.screen, "Network did not open on Narrow");
                Panels.close();
                wait(20);
                check(net.rendered && !net.open && net.screen === bar.screen, "Released screen during dismissal");
                Panels.open("network", wide.screen);
                wait(25);
                check(net.open && net.screen === wide.screen, "Reopen during close ignored Wide");
                Panels.open("network", bar.screen);
                wait(25);
                check(net.open && net.screen === bar.screen, "Open network ignored a new monitor");
                shell.closingScreen = bar.screen;
                shell.movedDuringClose = false;
                Panels.open("audio", wide.screen);
                wait(20);
                check(net.rendered && !net.open && net.screen === bar.screen && audioPopup.screen === wide.screen,
                      "Handoff moved the closing popover");
                wait(Theme.durNormal + 30);
                check(!net.rendered && !shell.movedDuringClose, "Network changed screen before unmapping");
                shell.closingScreen = null;
                Panels.open("network");
                wait(30);
                check(net.open && net.screen === normal, "Shortcut reused the old origin");
                Panels.close();
                wait(Theme.durNormal + 30);
                if (Theme.layout === "compact") {
                    Theme.setLayout("classic");
                    Panels.open("network", bar.screen);
                    wait(30);
                    check(net.open && net.screen === bar.screen, "Classic ignored the explicitly requested monitor");
                    Panels.close();
                    wait(Theme.durNormal + 30);
                }
            }
            function checkCalendar() {
                Panels.open("calendar", bar.screen);
                wait(Theme.durNormal + 30);
                const next = find(calendar.contentItem, i => i.icon === "󰅂");
                click(calendar, next);
                check(calendar.monthOffset === 1, "Calendar month navigation failed");
                const cells = [];
                function collect(item) {
                    if (!item.visible) return;
                    if (item.modelData?.day !== undefined) cells.push(item);
                    for (const child of item.children || []) collect(child);
                }
                collect(calendar.contentItem);
                check(cells.length === 42, "Missing calendar dates");
                for (const cell of cells.slice(35)) {
                    const label = find(cell, i => i.text === String(cell.modelData.day));
                    const end = cell.mapToItem(calendar.contentItem, cell.width, cell.height);
                    check(label && cell.height >= label.height && end.x <= calendar.width && end.y <= calendar.height,
                          "Bottom calendar week clipped at " + end.y);
                }
                Panels.close();
            }
            function checkProfileCentering() {
                Media.available = false;
                Fixture.toplevel = { title: "Editor", address: "fixture", lastIpcObject: {},
                                     workspace: Fixture.focusedWorkspace };
                const failures = [];
                for (const family of ["neobrix", "lifebinder"]) {
                    Theme.setFamily(family);
                    for (const mode of ["dawn", "dusk"]) {
                        Theme.setMode(mode);
                        for (const profile of ["classic", "compact", "lean", "classic"]) {
                            Theme.setLayout(profile);
                            wait(60);
                            const row = island(wide, "Workspace 1");
                            const slot = named(wide, "Workspace 1");
                            let card = slot;
                            while (card.parent !== row) card = card.parent;
                            const middle = card.mapToItem(wide.contentItem, card.width / 2, 0).x;
                            if (Math.abs(middle - wide.width / 2) > 1) {
                                failures.push([family, mode, profile].join("/") + " center=" + middle
                                              + " row x/width=" + [row.x, row.width] + " card width=" + card.width);
                            }
                            for (const label of ["Applications", "Calendar"]) {
                                const control = named(wide, label);
                                const outline = find(control, item => item.border && item.shadowOffset === 0);
                                const islandCard = control.parent.parent;
                                const top = outline.mapToItem(islandCard, 0, 0).y;
                                const bottom = islandCard.height - top - outline.height;
                                if (Math.min(top, bottom) < islandCard.border.width + 2)
                                    failures.push(profile + " " + label + " touches the island border");
                            }
                            if (profile === "classic") {
                                click(wide, named(wide, "Applications"));
                                if (Panels.current !== "launcher") failures.push("Launcher unreachable after " + mode);
                                Panels.close();
                                Hypr.addressed = "";
                                click(wide, named(wide, "Editor"));
                                if (Hypr.addressed !== "focus fixture") failures.push("Title unreachable after " + mode);
                            }
                        }
                    }
                }
                check(!failures.length, failures.join(" | "));
            }
            function reviewCases(which) {
                bar.contentItem.Window.window.x = bar.modelData.x;
                if (which === "centering") { checkProfileCentering(); return; }
                if (which === "tray") { checkTrayDismissal(); return; }
                for (const layout of ["compact", "lean"]) {
                    Theme.setLayout(layout);
                    wait(25);
                    if (which === "devices") checkDevices();
                    else if (which === "recovery") checkRecovery();
                    else if (which === "hints") checkDeviceHints();
                    else if (which === "screens") checkScreens();
                    else checkCalendar();
                }
                Theme.setLayout("classic");
                check(calendar.contentHeight === 384 && calendar.contentWidth === 324, "Classic calendar changed");
                if (which === "devices") {
                    check(audioPopup.contentHeight === 228 && micPopup.contentHeight === 228, "Classic device heights changed");
                    for (const [win, name] of [[audioPopup, "Sink 0"], [micPopup, "Source 0"]]) {
                        Panels.open(win.panel);
                        wait(Theme.durNormal + 30);
                        const first = find(win.contentItem, item => item.text === name);
                        const header = find(win.contentItem, item => item.text === "DEVICES" && item.font !== undefined);
                        check(first && header && first.mapToItem(header, 0, 0).y >= header.height,
                              "Classic first device overlaps fixed controls after layout round trip");
                        Panels.close();
                    }
                }
            }
            function exercise() {
                try {
                    const which = Quickshell.env("BAR_CASE");
                    if (which !== "bar") {
                        reviewCases(which);
                        console.log("BAR_PASS");
                        Qt.quit();
                        return;
                    }
                    Theme.setLayout("compact");
                    bar.contentItem.Window.window.x = bar.modelData.x;
                    WorkspaceMode.enabled = false;
                    Fixture.tray = Array(12).fill(trayItem);
                    Fixture.menuEntries = Array.from({length:25}, (_,i) => ({
                        text: "Command " + i, enabled: true, icon: "", isSeparator: false,
                        hasChildren: false, buttonType: 0, triggered: () => { Fixture.triggered = i; }
                    }));
                    Fixture.workspaces = Array.from({length:10}, (_,i) => ({id:i + 1,active:i === 9,focused:i === 9,urgent:false}));
                    wait(220);
                    const title = named(bar, Fixture.toplevel.title);
                    click(bar, title);
                    check(Hypr.addressed === "focus fixture", "Narrow title focus");
                    click(bar, title, Qt.MiddleButton);
                    check(Hypr.addressed === "close fixture", "Narrow title middle click");
                    checkGeometry();
                    const slot = named(bar,"Workspace 10");
                    click(bar,slot);
                    check(Hypr.chosen === 10, "Active workspace offscreen");
                    mouseWheel(slot,slot.width/2,slot.height/2,0,120);
                    check(Hypr.cycled === "m-1", "Workspace wheel");
                    mouseWheel(slot,slot.width/2,slot.height/2,960,0);
                    wait(35);
                    click(bar,named(bar,"Workspace 1"));
                    check(Hypr.chosen === 1, "Horizontal workspace scroll");
                    Fixture.workspaces = [...Fixture.workspaces];
                    click(bar,named(bar,"Calendar"));
                    check(Panels.current === "calendar" && Panels.originScreen === bar.screen,"Clock route");
                    click(bar,named(bar,"Control center"));
                    check(Panels.current === "control" && Panels.originScreen === bar.screen,"Gear route");
                    Panels.toggleControl("system");
                    check(Panels.current === "", "Control shortcut did not close bar-opened panel");
                    rows();
                    Theme.setLayout("lean");
                    wait(180);
                    checkGeometry();
                    click(bar,named(bar,"Workspace 10"));
                    open();
                    click(overflow,named(overflow,"Audio"));
                    check(Panels.current === "audio","Lean audio route");
                    open();
                    Theme.setLayout("compact");
                    Theme.setLayout("classic");
                    Theme.setLayout("compact");
                    wait(140);
                    check(!overflow.open && !Panels.overflowOwner,"Overflow survived layout change");
                    open();
                    Fixture.tray = [];
                    Fixture.workspaces = [];
                    Keyboard.available = false;
                    Bt.available = false;
                    Audio.hasSource = false;
                    Hw.hasBattery = false;
                    wait(180);
                    check(!find(wide.contentItem,i => i.Accessible.name === "More bar items"),
                          "Wide bar retained overflow");
                    click(wide, named(wide, "Audio"));
                    check(Panels.current === "audio" && Panels.originScreen === wide.screen, "Wide direct audio");
                    console.log("BAR_PASS");
                } catch (e) { console.log("BAR_FAIL " + e); }
                Qt.quit();
            }
        }
    }
    Timer { running: true; interval: 200; onTriggered: { runner.active = true; runner.item.exercise(); } }
}
