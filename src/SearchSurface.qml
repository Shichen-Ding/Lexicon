import QtQuick

Rectangle {
    required property bool focused

    radius: Window.window.searchRadius
    color: Qt.tint(Window.window.surfaceColor, Qt.alpha(theme.accent, focused ? 0.09 : 0.04))
    border.color: focused ? theme.accent : Qt.alpha(theme.accent, 0.36)
}
