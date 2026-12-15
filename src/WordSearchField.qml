import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import "Typography.js" as Typography

TextField {
    id: field
    required property string prompt
    property bool neutralBorder: false
    property bool filterOpen: false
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

    background: SearchSurface {
        focused: field.activeFocus || field.filterOpen
        neutralBorder: field.neutralBorder

        ControlsImpl.IconImage {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 19
            height: 19
            source: "qrc:/icons/search.svg"
            color: field.neutralBorder ? field.Window.window.textSecondary : theme.accent
        }

        Label {
            x: field.leftPadding
            width: Math.max(0, field.width - field.leftPadding - field.rightPadding)
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            visible: !field.length && !field.preeditText.length
            text: field.prompt
            font: field.font
            color: field.Window.window.textSecondary
            elide: Text.ElideRight
        }
    }
}
