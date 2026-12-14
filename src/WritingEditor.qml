import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

TextArea {
    id: editor
    required property string prompt
    required property int minimumHeight

    implicitHeight: Math.max(minimumHeight, contentHeight + topPadding + bottomPadding)
    topInset: 0
    topPadding: 16
    bottomPadding: 16
    leftPadding: 16
    rightPadding: 16
    font.family: lexiconTextFamily
    font.pixelSize: Typography.scaled(16, backend.fontSizePercent, Window.window)
    textFormat: TextEdit.PlainText
    wrapMode: TextEdit.Wrap
    selectByMouse: true

    background: Rectangle {
        color: "#17171b"
        radius: Math.min(10, theme.radius)
        border.color: editor.activeFocus ? theme.accent : "#363640"

        Label {
            x: editor.leftPadding
            y: editor.topPadding
            width: parent.width - editor.leftPadding - editor.rightPadding
            visible: !editor.length && !editor.preeditText.length
            text: editor.prompt
            font: editor.font
            color: "#aaaab6"
            wrapMode: Text.Wrap
        }
    }
}
