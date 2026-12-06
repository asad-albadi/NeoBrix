"""In-memory service boundaries for the offscreen Control Center."""
import json

LONG = "Extended fixture name " * 14
SUBSCRIPTIONS = """
    property int subscriptions: 0
    function subscribe() { subscriptions++; }
    function unsubscribe() { subscriptions--; }
"""


def write_services(folder):
    folder.mkdir()
    services = {}

    def define(name, properties, functions=""):
        fields = "\n".join(f"    property var {key}: {json.dumps(value)}" for key, value in properties.items())
        services[name] = f"pragma Singleton\nimport QtQuick\nQtObject {{\n{fields}\n{functions}\n}}\n"

    define("Panels", {"current": "", "controlTab": "system"}, """
    signal openingOn(string name, var screen)
    function open(name) { current = name; }
    function close() { current = ""; }
    function isOpen(name) { return current === name; }
    """)
    define("SysInfo", dict(displayName=LONG, username="user", hostname=LONG, uptimeText="3 days",
        distro=LONG, kernel=LONG, shellName="bash", cpuModel=LONG, gpuModel=LONG, machineModel=LONG,
        cpuUsage=.5, memUsage=.4, memUsedGiB=6, memTotalGiB=16, swapUsage=.3, diskUsage=.2,
        diskUsedGiB=20, diskTotalGiB=100, temperature=45, netRxRate=1, netTxRate=2, packageCount=123,
        packageNative=100, packageForeign=20, packageFlatpak=3, cpuCores=4, cpuThreads=8,
        cpuBaseGHz=2.0, cpuMaxGHz=4.0, gpuMemoryMiB=4096), SUBSCRIPTIONS + """
    function fmtRate(rate) { return rate + " KiB/s"; }
    function refreshPackages() {}
    function requestGpuMemory() {}
    """)
    define("Net", dict(connected=True, online=True, icon="N", visibleNetworks=[], hasWifi=True,
        hasWired=True, wired=dict(name="Ethernet adapter"), wifi=dict(name="Wireless adapter"),
        wiredIpv4="—", wifiIpv4="—", wiredHasLink=False, wiredEnabled=False, wiredConnected=False, primaryIsWired=False, wifiEnabled=True,
        wifiConnected=False, wifiSignal=0, wifiNetworkName="", wifiSpeed=0, wiredSpeed=0), """
    function beginScan() {}
    function endScan() {}
    function glyphFor(signal) { return "W"; }
    """)
    define("Bt", dict(enabled=False, available=True, devices=[], adapter=None, discovering=False, statusText="Off", icon="B"))
    define("Ai", dict(refreshing=False, visibleProviders=[dict(id="codex", name="Codex", plan="Plus",
        installed=True, authenticated=True, status="Ready", accountLabel="Fixture user", limits=[
            dict(label="Usage", usedPercent=25, resetsAt="2026-12-07") for _ in range(5)],
        activity=dict(todayTokens=4000, weekSessions=10), sessions=[], dashboardUrl="")], error=""), """
    function refresh() {}
    function isVisible(id) { return false; }
    """)
    define("Monitors", dict(list=[], count=0, profiles=[], pending=False, pendingSeconds=0, lastError="",
                            currentSetSaved=False, transformOptions=[]), SUBSCRIPTIONS + "function gapIn(screens) { return false; }")
    define("Rec", dict(recording=False), SUBSCRIPTIONS + "function toggle() { recording = !recording; }")
    define("Idle", dict(inhibited=False), "function refresh() {}\nfunction toggle() { inhibited = !inhibited; }")
    define("Notifs", dict(count=0, doNotDisturb=False, history=[], read=False),
           SUBSCRIPTIONS + "function markAllRead() { read = true; }")
    define("Session", dict(locked=False), "function lock() { locked = true; }")
    define("Hw", dict(hasTemperature=True, hasBacklight=True))
    define("Backlight", dict(value=.2), "function set(v) { value = v; }")
    define("Audio", dict(hasSink=True, hasSource=True, muted=False, micMuted=False, volume=.2, micVolume=.3,
                         sinkName=LONG, sourceName=LONG, volumeIcon="S", micIcon="M",
                         sinks=[{"nickname": LONG}, {"description": "USB headset"}]), """
    property var sink: sinks[0]
    function setVolume(v) { volume = v; }
    function setMicVolume(v) { micVolume = v; }
    function toggleMute() { muted = !muted; }
    function toggleMicMute() { micMuted = !micMuted; }
    function setDefaultSink(node) { sink = node; }
    """)
    define("Media", dict(available=True, playing=False, canToggle=True, canGoNext=True, canGoPrevious=True,
                         canSeek=True, length=100, position=25, progress=.25, artUrl="", title=LONG,
                         artist=LONG, album=LONG, identity=LONG, players=[{"identity": LONG}, {"identity": "MPV"}],
                         track=0, subscriptions=0), """
    property var active: players[0]
    function subscribePosition() { subscriptions++; }
    function unsubscribePosition() { subscriptions--; }
    function fmtTime(sec) { return "0:25"; }
    function toggle() { playing = !playing; }
    function next() { track++; }
    function previous() { track--; }
    function seekTo(v) { progress = v; }
    function selectPlayer(p) { active = p; }
    """)
    define("WorkspaceMode", dict(enabled=True, spaces=5), "function refresh() {}")
    (folder / "qmldir").write_text("".join(f"singleton {name} 1.0 {name}.qml\n" for name in services))
    for name, source in services.items():
        (folder / f"{name}.qml").write_text(source)
