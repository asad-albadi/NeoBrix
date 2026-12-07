pragma Singleton

// ─────────────────────────────────────────────────────────────────────────────
//  Wallpaper selection.
//
//  The shell draws the wallpaper itself (see Wallpaper/Wallpaper.qml) rather than
//  running a wallpaper daemon. hyprpaper 0.8.4 on this machine never registers a
//  wallpaper target — it reports "Monitor <name> has no target" for every config
//  syntax and crashes on some of its IPC verbs — and rendering the image in the
//  shell removes a daemon, an IPC protocol and a process from the session while
//  giving us a crossfade for free.
//
//  The selection lives in a single state file which is *watched*, so
//  `neobrix-wallpaper` only has to write a path — no IPC round trip.
// ─────────────────────────────────────────────────────────────────────────────

import QtQuick
import Quickshell
import Quickshell.Io
// Safe to import: Theme depends only on QtQuick/Quickshell, so there is no cycle.
import qs.Theme

Singleton {
    id: root

    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME")
                                         || Quickshell.env("HOME") + "/.local/state")
                                        + "/neobrix/wallpaper"
    readonly property string wallpaperDir: (Quickshell.env("NEOBRIX_WALLPAPERS")
                                            || (Quickshell.env("XDG_DATA_HOME")
                                                || Quickshell.env("HOME") + "/.local/share")
                                               + "/neobrix/wallpapers").replace(/\/+$/, "") || "/"

    // Absolute path of the current wallpaper, or "" when none is set.
    property string current: ""
    property var available: []

    function setWallpaper(path) {
        if (!path) return;
        root.current = path;
        selection.setText(path + "\n");
    }

    function next() {
        if (available.length === 0) return;
        const i = available.indexOf(current);
        setWallpaper(available[(i + 1) % available.length]);
    }

    function previous() {
        if (available.length === 0) return;
        const i = available.indexOf(current);
        setWallpaper(available[(i - 1 + available.length) % available.length]);
    }

    // Built-in names are reserved in the wallpaper directory. A custom
    // dawn/dusk pair keeps its own stem when the palette family changes.
    function builtinParts(path) {
        const prefix = wallpaperDir === "/" ? wallpaperDir : wallpaperDir + "/";
        if (!path.startsWith(prefix)) return null;
        return /^(neobrix|lifebinder)(-blocks|-wadi|-courtyard|-switchyard|-paper-stack)?-(dawn|dusk)\.png$/
            .exec(path.slice(prefix.length));
    }

    function pairedWith(path, mode) {
        const builtin = builtinParts(path);
        const custom = /^(.*)-(dawn|dusk)\.(png|jpg|jpeg|webp)$/.exec(path);
        if (!builtin && !custom) return "";
        const directory = path.slice(0, path.lastIndexOf("/") + 1);
        const want = builtin ? directory + Theme.family + (builtin[2] || "") + "-" + mode + ".png"
                             : custom[1] + "-" + mode + "." + custom[3];
        return available.indexOf(want) !== -1 ? want : "";
    }

    function isBuiltin(path) { return builtinParts(path) !== null; }

    readonly property bool onPairedWallpaper:
        isBuiltin(current) || pairedWith(current, Theme.dark ? "dawn" : "dusk") !== ""

    // Follows the theme: dawn/dusk each have a matching wallpaper if present.
    function matchTheme(mode) {
        const paired = pairedWith(current, mode);
        if (paired !== "") {
            if (paired !== current) setWallpaper(paired);
            return true;
        }
        // No pair for the current image — fall back to the default for the mode.
        const want = Theme.family + "-" + mode + ".png";
        for (const p of available)
            if (p.endsWith(want)) { setWallpaper(p); return true; }
        return false;
    }

    // Keep the desktop coherent when the palette flips, but never override a
    // wallpaper the user picked deliberately: only images that are part of a
    // dawn/dusk pair are swapped.
    Connections {
        target: Theme
        function onModeChanged() {
            if (root.onPairedWallpaper)
                root.matchTheme(Theme.mode);
        }
        function onFamilyChanged() {
            root.refresh();
            if (root.isBuiltin(root.current))
                root.matchTheme(Theme.mode);
        }
        function onApplyingChanged() {
            if (!Theme.applying) root.refresh();
        }
    }

    // Until the saved selection has been read, `current` being empty means "not
    // known yet", not "nothing selected" — see the fallback in the lister below.
    property bool selectionResolved: false

    FileView {
        id: selection
        path: root.stateFile
        preload: true
        watchChanges: true
        printErrors: false
        onLoaded: {
            const p = text().trim();
            if (p !== "") root.current = p;
            root.selectionResolved = true;
        }
        // No state file yet (first run) — there is nothing to restore, so the
        // fallback is free to choose.
        onLoadFailed: root.selectionResolved = true
        onFileChanged: reload()
    }

    // Directory listing. Cheap and rare — refreshed at startup and whenever the
    // selection changes (a new file is usually why the selection changed).
    Process {
        id: lister
        command: ["sh", "-c",
            "find \"$1\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' " +
            "-o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort",
            "sh", root.wallpaperDir]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const list = text.split("\n").filter(path => {
                    if (path.trim() === "") return false;
                    const builtin = root.builtinParts(path);
                    return !builtin || builtin[1] === Theme.family;
                });
                root.available = list;
                // Fall back to the first wallpaper only once we know there is no
                // saved selection. This listing usually finishes before the state
                // file has been read, and the unguarded fallback then overwrote
                // the user's chosen wallpaper with whatever sorted first — which
                // is how a deliberate choice silently became the "blocks" variant
                // after a reboot.
                if (root.selectionResolved && root.current === "" && list.length > 0)
                    root.setWallpaper(list[0]);
                if (root.isBuiltin(root.current)) root.matchTheme(Theme.mode);
            }
        }
    }

    // The listing and the state-file read race each other, so whichever finishes
    // last has to apply the fallback. This is the other half of the guard in the
    // lister above.
    onSelectionResolvedChanged: {
        if (selectionResolved && current === "" && available.length > 0)
            setWallpaper(available[0]);
        if (selectionResolved && isBuiltin(current)) matchTheme(Theme.mode);
    }

    function refresh() { lister.running = true; }

    // hyprlock cannot read the wallpaper directly — it renders a normalised copy
    // in the state dir. `neobrix-wallpaper apply` regenerates that copy, but the
    // shell changes the wallpaper by writing the state file (see matchTheme), so
    // the lock screen would keep showing the previous image. Regenerate it here.
    Process {
        id: lockBackground
        command: ["neobrix-wallpaper", "lock-background"]
    }

    onCurrentChanged: {
        refreshTimer.restart();
        lockBackgroundTimer.restart();
    }

    // Debounced: cycling wallpapers quickly should not spawn a magick per step.
    Timer {
        id: lockBackgroundTimer
        interval: 900
        onTriggered: lockBackground.running = true
    }
    Timer {
        id: refreshTimer
        interval: 500
        onTriggered: lister.running = true
    }

    // Lets scripts and keybinds drive the wallpaper without writing files.
    IpcHandler {
        target: "wallpaper"

        function set(path: string): void { root.setWallpaper(path); }
        function next(): void { root.next(); }
        function previous(): void { root.previous(); }
        function get(): string { return root.current; }
        function list(): string { return root.available.join("\n"); }
        function refresh(): void { root.refresh(); }
    }
}
