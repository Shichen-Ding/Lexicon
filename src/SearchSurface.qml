import QtQuick

Rectangle {
    required property bool focused
    property bool neutralBorder: false

    radius: Window.window.searchRadius
    color: Window.window.surfaceColor
    border.color: focused ? theme.accent
        : neutralBorder ? Window.window.lineColor : Qt.alpha(theme.accent, 0.52)
}
