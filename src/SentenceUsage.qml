import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

Column {
    id: usage
    spacing: 14
    property var entries: []
    property int limit: 25
    readonly property var matches: {
        const term = search.text.trim().toLowerCase()
        return term ? entries.filter(item => item.word.toLowerCase().includes(term)
            || item.sentence.toLowerCase().includes(term)) : entries
    }

    function refresh() {
        entries = visible ? backend.sentenceUsage() : []
    }

    onVisibleChanged: refresh()
    Connections {
        target: backend
        enabled: usage.visible
        function onPracticeChecked() { usage.refresh() }
    }

    WordSearchField {
        id: search
        width: parent.width
        neutralBorder: true
        prompt: qsTr("Search words or sentences")
        Accessible.name: prompt
        onTextChanged: usage.limit = 25
    }

    Label {
        visible: usage.matches.length === 0
        width: parent.width
        text: usage.entries.length ? qsTr("No matching sentences.")
            : qsTr("Write a sentence in Sentences to see your drafts and revisions here.")
        color: Window.window.textSecondary
        wrapMode: Text.Wrap
        font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
    }

    Repeater {
        model: usage.matches.slice(0, usage.limit)
        delegate: Column {
            required property var modelData
            required property int index
            width: parent.width
            spacing: 6

            Rectangle {
                visible: index > 0
                width: parent.width
                height: 1
                color: Window.window.lineColor
            }
            Flow {
                width: parent.width
                spacing: 10
                Label {
                    text: modelData.word
                    textFormat: Text.PlainText
                    width: Math.min(implicitWidth, parent.width)
                    wrapMode: Text.Wrap
                    color: theme.accent
                    font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                }
                Label {
                    text: [modelData.draft ? qsTr("Draft") : modelData.revised ? qsTr("Revision") : "",
                        modelData.time ? new Date(modelData.time).toLocaleString(Qt.locale(), Locale.ShortFormat) : ""]
                        .filter(Boolean).join(" · ")
                    color: Window.window.textSecondary
                    font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
                }
            }
            TextEdit {
                width: parent.width
                readOnly: true
                selectByMouse: true
                textFormat: TextEdit.PlainText
                text: modelData.sentence
                wrapMode: TextEdit.Wrap
                font.family: lexiconTextFamily
                font.pixelSize: Typography.scaled(16, backend.fontSizePercent, Window.window)
                color: Window.window.textPrimary
            }
        }
    }

    Button {
        visible: usage.matches.length > usage.limit
        text: qsTr("Show more")
        flat: true
        onClicked: usage.limit += 25
        ClickCursor {}
    }
}
