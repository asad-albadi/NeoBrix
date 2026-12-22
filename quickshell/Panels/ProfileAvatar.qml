import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import qs.Components
import qs.Theme

BrixCard {
    id: root

    required property string displayName
    property string error: ""
    property bool saving: false
    property bool resetting: false
    property string selectedPath: ""
    readonly property url savedUrl: fileUrl(storage.path)
    readonly property bool hasPhoto: photo.status === Image.Ready
    readonly property bool busy: saving || selectedPath !== ""
    readonly property bool picking: picker.running

    radius: Theme.radiusSm
    color: Theme.primary
    shadowOffset: Theme.shadowSm
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: "Change profile image"
    Accessible.onPressAction: choose()
    Keys.onReturnPressed: choose()
    Keys.onSpacePressed: choose()

    function choose() {
        if (busy || picking) return;
        error = "";
        picker.running = true;
    }

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function select(path) {
        if (busy) return;
        if (!path.startsWith("/")) {
            error = "Choose a local image file.";
            return;
        }
        selectedPath = path;
    }

    function finishSelection(message) {
        selectedPath = "";
        selected.path = "";
        saving = false;
        error = message;
    }

    function reset() {
        if (busy) return;
        resetting = true;
        saving = true;
        storage.setText("");
    }

    Process {
        id: picker
        workingDirectory: Quickshell.env("HOME")
        command: ["env", "zenity", "--file-selection", "--title=Choose a profile image",
                  "--file-filter=Images | *.png *.jpg *.jpeg *.webp *.gif *.bmp", "--file-filter=All files | *"]
        stdout: StdioCollector { id: pickerResult }
        stderr: StdioCollector {}
        onExited: (code, status) => {
            if (code === 0 && status === 0) {
                root.select(pickerResult.text.replace(/\n$/, ""));
            } else if (code !== 1 || status !== 0) {
                root.error = "Could not open the file picker.";
            }
        }
    }

    Image {
        id: candidate
        visible: false
        asynchronous: true
        cache: false
        sourceSize: Qt.size(192, 192)
        source: root.selectedPath === "" ? "" : root.fileUrl(root.selectedPath)
        onStatusChanged: {
            if (status === Image.Ready) {
                selected.path = root.selectedPath;
            } else if (status === Image.Error) {
                root.finishSelection("Could not open that image.");
            }
        }
    }

    FileView {
        id: selected
        preload: true
        printErrors: false
        onLoaded: {
            if (path === "") return;
            root.saving = true;
            storage.setData(data());
        }
        onLoadFailed: if (path !== "") root.finishSelection("Could not read that image.")
    }

    FileView {
        id: storage
        path: Quickshell.statePath("profile-avatar")
        preload: true
        printErrors: false
        atomicWrites: true
        onLoaded: if (!root.saving && data().byteLength > 0) photo.source = root.savedUrl
        onSaved: {
            photo.source = "";
            if (!root.resetting) photo.source = root.savedUrl;
            root.resetting = false;
            root.finishSelection("");
        }
        onSaveFailed: {
            root.resetting = false;
            root.finishSelection("Could not save the profile image.");
        }
    }

    Image {
        id: photo
        anchors.fill: parent
        anchors.margins: root.border.width + 2
        clip: true
        visible: root.hasPhoto
        asynchronous: true
        cache: false
        autoTransform: true
        sourceSize: Qt.size(192, 192)
        fillMode: Image.PreserveAspectCrop
    }

    Text {
        anchors.centerIn: parent
        visible: !root.hasPhoto
        text: root.displayName.charAt(0).toUpperCase() || "?"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXl + 4
        font.weight: Theme.weightHeavy
        color: Theme.onAccent
    }

    BrixCard {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.border + 2
        width: 15
        height: 15
        radius: Theme.radiusXs
        shadowOffset: 0
        border.width: 1
        color: Theme.surface

        Text {
            anchors.centerIn: parent
            text: "󰏫"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            color: Theme.foreground
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.LeftButton) root.choose();
            else if (root.hasPhoto && !root.busy) resetMenu.popup();
        }
    }

    Controls.Menu {
        id: resetMenu
        popupType: Controls.Popup.Item
        Controls.MenuItem {
            text: "Use default initial"
            onTriggered: root.reset()
        }
    }

    BrixTooltip {
        anchorItem: root
        visible: mouse.containsMouse && !root.picking && !resetMenu.visible
        text: root.hasPhoto ? "Change profile image · Right-click to reset" : "Change profile image"
    }
}
