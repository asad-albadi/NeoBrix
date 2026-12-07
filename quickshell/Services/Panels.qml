pragma Singleton

// ─────────────────────────────────────────────────────────────────────────────
//  Single source of truth for which panel is on screen.
//
//  Only one panel is ever open at a time, which keeps focus handling simple and
//  matches how the Neobrix dashboard behaves. Hyprland keybinds drive this
//  through either GlobalShortcut (preferred, no process spawn) or `qs ipc`.
// ─────────────────────────────────────────────────────────────────────────────

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Theme
import qs.Services

Singleton {
    id: root

    // "" | launcher | control | calendar | session | clipboard | notifications
    //    | barOverflow | keyboard | audio | mic | bluetooth | network | power   (bar popovers)
    property string current: ""

    // Screen x of the bar item the open popover hangs under. One value is
    // enough because only one panel is ever open, and it has to be told rather
    // than computed: which indicators exist depends on the hardware, so their
    // positions are not fixed and a hardcoded offset would drift the moment a
    // machine has no battery or no bluetooth.
    property real popoverAnchorX: 0
    // The output explicitly chosen by the action opening the panel.
    property var originScreen: null
    property var overflowOwner: null
    onCurrentChanged: if (current !== "barOverflow") overflowOwner = null
    onOverflowOwnerChanged: if (!overflowOwner && current === "barOverflow") close()
    Connections {
        target: Theme
        function onLayoutChanged() { if (root.isOpen("barOverflow")) root.close(); }
    }

    function toggleBarOverflow(bar, anchorX) {
        if (current === "barOverflow" && overflowOwner === bar) { close(); return; }
        overflowOwner = bar;
        popoverAnchorX = anchorX;
        open("barOverflow", bar.screen);
    }

    // Sub-view inside the control center.
    readonly property var controlTabs: ["system", "connectivity", "displays", "ai", "other", "notifications"]
    property string controlTab: "system"

    readonly property bool anyOpen: current !== ""

    // Notify the destination before mapping, including when an already-open
    // popup is requested on another output. A closing popup keeps its screen.
    signal openingOn(string name, var screen)
    function open(name, screen) {
        originScreen = screen || null;
        openingOn(name, originScreen);
        current = name;
    }
    function togglePopover(name, anchorX, screen) {
        popoverAnchorX = anchorX;
        toggle(name, screen);
    }
    function close() { current = ""; originScreen = null; }
    function toggle(name, screen) {
        if (current === name && (!screen || originScreen === screen)) close();
        else open(name, screen);
    }
    function isOpen(name) { return current === name; }

    // An unknown tab name would leave the control center on screen with every
    // tab body hidden — a blank panel. Fall back to system instead.
    function resolveTab(tab) {
        return controlTabs.indexOf(tab) !== -1 ? tab : "system";
    }

    function openControl(tab, screen) {
        controlTab = resolveTab(tab);
        open("control", screen);
    }
    function toggleControl(tab, screen) {
        const want = resolveTab(tab);
        if (current === "control" && controlTab === want && (!screen || originScreen === screen)) {
            close();
        } else {
            controlTab = want;
            open("control", screen);
        }
    }

    // ── external control ────────────────────────────────────────────────────
    // qs -c neobrix ipc call panels toggle launcher
    IpcHandler {
        target: "panels"

        function toggle(panel: string): void { root.toggle(panel); }
        function open(panel: string): void { root.open(panel); }
        function close(): void { root.close(); }
        function control(tab: string): void { root.toggleControl(tab); }
        function state(): string { return root.current; }
    }

    IpcHandler {
        target: "layout"
        function get(): string { return Theme.layout; }
        function set(value: string): void { Theme.setLayout(value); }
    }

    // Theme control, also reachable as `qs -c neobrix ipc call theme toggle`.
    IpcHandler {
        target: "theme"

        function toggle(): void { Theme.toggleMode(); }
        function set(mode: string): void {
            Theme.setMode(mode);
        }
        function get(): string { return Theme.mode; }
        function setFamily(family: string): void { Theme.setFamily(family); }
        function family(): string { return Theme.family; }
        function applying(): bool { return Theme.applying; }
    }

    // ── Hyprland global shortcuts ───────────────────────────────────────────
    // Bound in hypr/config/binds.lua via the `global` dispatcher. These carry no
    // process-spawn cost, unlike shelling out to `qs ipc`.
    GlobalShortcut {
        appid: "neobrix"
        name: "launcher"
        description: "Toggle the Neobrix application launcher"
        onPressed: root.toggle("launcher")
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "control"
        description: "Toggle the Neobrix control center"
        onPressed: {
            const monitorName = Hyprland.focusedMonitor?.name;
            const screen = Array.from(Quickshell.screens).find(output => output.name === monitorName);
            root.toggleControl("system", screen);
        }
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "notifications"
        description: "Toggle the Neobrix notification center"
        onPressed: root.toggleControl("notifications")
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "calendar"
        description: "Toggle the Neobrix calendar panel"
        onPressed: root.toggle("calendar")
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "session"
        description: "Toggle the Neobrix session menu"
        onPressed: root.toggle("session")
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "clipboard"
        description: "Toggle the Neobrix clipboard history"
        onPressed: root.toggle("clipboard")
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "theme"
        description: "Toggle the Neobrix light/dark theme"
        onPressed: Theme.toggleMode()
    }

    // ── media keys ──────────────────────────────────────────────────────────
    // Handled here over MPRIS rather than by shelling out to playerctl, so the
    // media keys need no extra package and cost no process spawn.
    GlobalShortcut {
        appid: "neobrix"
        name: "media-toggle"
        description: "Play/pause the active media player"
        onPressed: Media.toggle()
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "media-next"
        description: "Next track"
        onPressed: Media.next()
    }
    GlobalShortcut {
        appid: "neobrix"
        name: "media-previous"
        description: "Previous track"
        onPressed: Media.previous()
    }
}
