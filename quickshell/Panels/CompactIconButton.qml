import QtQuick
import qs.Theme
import qs.Components

BrixIconButton {
    id: root
    required property string label
    Accessible.name: label
    tooltip: Theme.compact ? "" : label
    BrixTextHint { parent: root; hoverEnabled: Theme.compact; aboveControl: true; text: root.label }
}
