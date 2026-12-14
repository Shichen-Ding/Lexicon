import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

TextField {
    id: field
    required property string prompt
    implicitHeight: Math.max(40, contentHeight + 14)
    font.family: lexiconTextFamily
    font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
    topInset: 0
    bottomInset: 0
    topPadding: 4
    bottomPadding: 4
    leftPadding: 39
    rightPadding: 12
    selectByMouse: true
    Accessible.name: prompt

    background: Rectangle {
        color: field.Window.window.surfaceColor
        radius: field.Window.window.searchRadius
        border.color: field.activeFocus ? Qt.alpha(theme.accent, 0.68) : field.Window.window.lineColor

        Image {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 19
            height: 19
            source: "qrc:/icons/search.svg"
        }

        Label {
            x: field.leftPadding
            width: Math.max(0, field.width - field.leftPadding - field.rightPadding)
            anchors.verticalCenter: parent.verticalCenter
            visible: !field.length && !field.preeditText.length
            text: field.prompt
            font: field.font
            color: field.Window.window.textSecondary
            elide: Text.ElideRight
        }
    }
}
