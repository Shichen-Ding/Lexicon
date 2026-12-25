import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import "Typography.js" as Typography

Dialog {
    id: demo
    objectName: "practiceDemo"
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(560, parent.width - 24)
    height: Math.min(390, parent.height - 24)
    modal: true
    title: qsTr("Practice preview")
    standardButtons: Dialog.Close
    background: Rectangle {
        color: Window.window.color
        border.color: Window.window.lineColor
        radius: 16
    }
    onOpened: {
        preview.previewCount = 3
        viewport.contentItem.contentY = 0
    }

    contentItem: ScrollView {
        id: viewport
        clip: true
        contentWidth: availableWidth
        Column {
            width: viewport.availableWidth
            spacing: 14

            Flow {
                width: parent.width
                spacing: 8
                Button {
                    text: qsTr("5 words")
                    icon.source: "qrc:/icons/key.svg"
                    Material.foreground: theme.accent
                    onClicked: preview.previewCount = 5
                    ClickCursor {}
                }
                Button {
                    text: qsTr("15 words")
                    icon.source: "qrc:/icons/key.svg"
                    Material.foreground: theme.accent
                    onClicked: preview.previewCount = 15
                    ClickCursor {}
                }
                Button {
                    text: qsTr("Reset")
                    flat: true
                    onClicked: preview.previewCount = 3
                    ClickCursor {}
                }
            }
            Label {
                width: parent.width
                text: qsTr("Use the keys to preview unlocks. Only words in your Wordbook count toward real access.")
                color: Window.window.textSecondary
                font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                wrapMode: Text.Wrap
            }
            PracticeMenu {
                id: preview
                width: parent.width
                previewCount: 3
            }
        }
    }
}
