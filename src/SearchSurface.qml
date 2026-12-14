import QtQuick

Rectangle {
    required property bool focused

    radius: Window.window.searchRadius
    color: Window.window.surfaceColor
    border.color: focused ? theme.accent : Qt.alpha(theme.accent, 0.52)
}
