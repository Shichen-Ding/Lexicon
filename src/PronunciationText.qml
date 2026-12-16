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
    readonly property var forms: {
        backend.wordPronunciationRevision
        backend.pronunciationFormat
        return backend.displayPronunciations(word, preferred)
    }
    readonly property bool offerEstimate: word.length > 0 && !forms.length
        && backend.canEstimatePronunciation(word)
    visible: forms.length > 0 || offerEstimate
    onWordChanged: error = ""

    Text {
        objectName: "wordCardPronunciation"
        width: parent.width
        visible: text.length > 0
        text: row.forms.join("   ·   ")
        color: row.ink
        font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }
    Button {
        id: estimate
        visible: row.offerEstimate
        enabled: !row.modelSettings.busy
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
        function onPronunciationEstimateFailed(word, message) {
            if (row.word === word)
                row.error = message
        }
    }
}
