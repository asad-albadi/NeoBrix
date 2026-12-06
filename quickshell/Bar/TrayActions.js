// StatusNotifierItem menus take precedence on menu-only entries for all buttons.
function activate(item, button, menu, anchor) {
    if (button === Qt.RightButton || item.onlyMenu) {
        if (item.hasMenu) menu.openAt(anchor, item);
    } else if (button === Qt.MiddleButton) {
        item.secondaryActivate();
    } else {
        item.activate();
    }
}
