import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import "Typography.js" as Typography

Column {
    id: demo
    spacing: 14
    property int words: 3

    Flow {
        width: parent.width
        spacing: 8
        Button {
            text: qsTr("5 words")
            icon.source: "qrc:/icons/key.svg"
            Material.foreground: theme.accent
            onClicked: demo.words = 5
            ClickCursor {}
        }
        Button {
            text: qsTr("15 words")
            icon.source: "qrc:/icons/key.svg"
            Material.foreground: theme.accent
            onClicked: demo.words = 15
            ClickCursor {}
        }
        Button {
            text: qsTr("Reset")
            flat: true
            onClicked: demo.words = 3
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
        width: parent.width
        previewCount: demo.words
    }
}
