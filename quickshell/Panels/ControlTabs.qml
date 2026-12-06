import QtQuick
import qs.Components
import qs.Theme
import qs.Services

Repeater {
    model: ["system", "connectivity", "displays", "ai", "notifications", "other"]
    delegate: BrixButton {
        required property string modelData
        readonly property string label: modelData === "ai" ? "AI" : modelData.charAt(0).toUpperCase() + modelData.slice(1)
        text: label.toUpperCase()
        Accessible.name: label
        Accessible.role: Accessible.Button
        Accessible.onPressAction: clicked()
        icon: ({
            system: "󰒓", connectivity: Net.connected ? Net.icon : "󰤭", displays: "󰍹",
            ai: "󱙺", notifications: Notifs.count > 0 ? "󱅫" : "󰂚", other: "󰒓"
        })[modelData]
        fontSize: Theme.fontSm
        active: Panels.controlTab === modelData
        activeAccent: ({
            system: Theme.secondary, connectivity: Theme.info, displays: Theme.tertiary,
            ai: Theme.warning, notifications: Theme.pink, other: Theme.tertiary
        })[modelData]
        onClicked: {
            Panels.controlTab = modelData;
            if (modelData === "notifications") Notifs.markAllRead();
        }
    }
}
