import QtQuick.Layouts
import qs.Theme
import qs.Services

RowLayout {
    spacing: Theme.spaceSm
    CompactIconButton {
        icon: Theme.dark ? "󰖨" : "󰖔"
        label: Theme.dark ? "Switch to light theme" : "Switch to dark theme"
        onClicked: Theme.toggleMode()
    }
    CompactIconButton {
        icon: "󰐥"; accent: Theme.error; label: "Session"
        onClicked: Panels.open("session")
    }
    CompactIconButton {
        icon: "󰅖"; label: "Close"
        onClicked: Panels.close()
    }
}
