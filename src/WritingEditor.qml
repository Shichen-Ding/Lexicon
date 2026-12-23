import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

TextArea {
    id: editor
    required property string prompt
    required property int minimumHeight
    property bool embedded: false

    implicitHeight: Math.max(minimumHeight, contentHeight + topPadding + bottomPadding)
    topInset: 0
    topPadding: 16
    bottomPadding: 16
    leftPadding: 16
    rightPadding: 16
    font.family: lexiconTextFamily
    font.pixelSize: Typography.scaled(16, backend.fontSizePercent, Window.window)
    placeholderTextColor: "#aaaab6"
    textFormat: TextEdit.PlainText
    wrapMode: TextEdit.Wrap
    selectByMouse: true

    background: Rectangle {
        color: editor.embedded ? "transparent" : "#17171b"
        border.width: editor.embedded ? 0 : 1
        radius: Math.min(10, theme.radius)
        border.color: editor.activeFocus ? theme.accent : "#363640"

        Label {
            x: editor.leftPadding
            y: editor.topPadding
            width: parent.width - editor.leftPadding - editor.rightPadding
            visible: !editor.length && !editor.preeditText.length
            text: editor.prompt
            font: editor.font
            color: editor.placeholderTextColor
            wrapMode: Text.Wrap
        }
    }
}
