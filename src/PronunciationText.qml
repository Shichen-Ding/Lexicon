import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

Column {
    id: row
    required property string word
    required property ModelSettings modelSettings
    property var preferred: []
    property color ink: "#9898a2"
    property string error: ""
    property int formatOverride: -1
    readonly property int currentFormat: formatOverride < 0 ? backend.pronunciationFormat : formatOverride
    readonly property int nextFormat: (currentFormat + 1) % (backend.pronunciationFormat === 2 ? 3 : 2)
    readonly property var forms: {
        backend.wordPronunciationRevision
        return backend.displayPronunciations(word, preferred, currentFormat)
    }
    readonly property bool offerEstimate: word.length > 0 && !forms.length
        && backend.canEstimatePronunciation(word)
    visible: forms.length > 0 || offerEstimate
    onWordChanged: {
        error = ""
        formatOverride = -1
    }

    AbstractButton {
        id: pronunciation
        objectName: "pronunciationSwitch"
        width: Math.min(row.width, implicitWidth)
        implicitWidth: contentItem.implicitWidth
        implicitHeight: contentItem.implicitHeight
        visible: text.length > 0
        text: row.forms.join("   ·   ")
        hoverEnabled: true
        Accessible.description: row.nextFormat === 0 ? qsTr("Show IPA")
            : row.nextFormat === 1 ? qsTr("Show simplified pronunciation") : qsTr("Show both pronunciations")
        onClicked: row.formatOverride = row.nextFormat
        ClickCursor {}
        HoverTip {
            y: pronunciation.height + 6
            visible: pronunciation.hovered
            text: pronunciation.Accessible.description
        }
        contentItem: Text {
            objectName: "wordCardPronunciation"
            text: pronunciation.text
            color: pronunciation.hovered || pronunciation.visualFocus ? theme.accent : row.ink
            font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
        }
    }
    Button {
        id: estimate
        visible: row.offerEstimate
        enabled: row.offerEstimate && !row.modelSettings.busy
        flat: true
        text: qsTr("Estimate pronunciation with AI")
        onClicked: {
            if (!row.modelSettings.modelReady())
                return
            row.error = ""
            backend.estimatePronunciation(row.word, row.modelSettings.provider.endpoint,
                                          row.modelSettings.provider.model, row.modelSettings.apiKey)
        }
        ClickCursor {}
    }
    Label {
        width: parent.width
        text: row.error
        visible: text.length > 0 && estimate.visible
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
    }
    Connections {
        target: backend
        function onPronunciationFormatChanged() { row.formatOverride = -1 }
        function onPronunciationEstimateFailed(word, message) {
            if (row.word === word)
                row.error = message
        }
    }
}
