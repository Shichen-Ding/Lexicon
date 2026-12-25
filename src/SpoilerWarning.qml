import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

ColumnLayout {
    id: warning
    signal accepted()
    spacing: 16
    readonly property string phrase: "I am a developer."
    onVisibleChanged: if (!visible) entry.clear()

    ControlsImpl.IconImage {
        Layout.alignment: Qt.AlignHCenter
        source: "qrc:/icons/spoiler.svg"
        sourceSize: Qt.size(60, 60)
        color: theme.accent
    }

    component CenteredText: Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: Window.window.textSecondary
        font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
    }

    CenteredText {
        text: qsTr("Spoiler warning!")
        color: theme.accent
        font.pixelSize: Typography.scaled(20, backend.fontSizePercent, Window.window)
        font.weight: Font.Bold
    }
    CenteredText {
        text: qsTr("This section may reveal hidden features and unlocking conditions that are meant to be discovered naturally.")
        lineHeight: 1.15
    }

    TextMetrics {
        id: measure
        text: warning.phrase
        font.family: "monospace"
        font.pixelSize: Typography.scaled(20, backend.fontSizePercent, Window.window)
    }

    Item {
        id: prompt
        Layout.topMargin: 12
        Layout.fillWidth: true
        implicitHeight: entry.implicitHeight + 10
        readonly property real fontSize: Math.max(1, Math.floor(measure.font.pixelSize
            * Math.min(1, width / Math.max(1, measure.advanceWidth))))

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            layoutDirection: Qt.LeftToRight
            TextInput {
                id: entry
                objectName: "spoilerPhrase"
                activeFocusOnTab: true
                Accessible.name: qsTr("Type %1 to open Developer settings").arg(warning.phrase)
                font.family: measure.font.family
                font.pixelSize: prompt.fontSize
                color: Window.window.textPrimary
                validator: RegularExpressionValidator {
                    regularExpression: new RegExp(warning.phrase.replace(".", "[.]"))
                }
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                cursorDelegate: Item {}
                onTextEdited: {
                    if (text === warning.phrase)
                        warning.accepted()
                }
                onCursorPositionChanged: if (cursorPosition !== length) cursorPosition = length
            }
            Text {
                id: remaining
                text: warning.phrase.slice(entry.length)
                font: entry.font
                color: Qt.alpha(Window.window.textSecondary, 0.6)
                Accessible.ignored: true
                Rectangle {
                    anchors.top: parent.bottom
                    anchors.topMargin: 3
                    width: remaining.implicitWidth / Math.max(1, remaining.text.length)
                    height: 2
                    color: theme.accent
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: entry.forceActiveFocus(Qt.MouseFocusReason)
        }
    }
    CenteredText {
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: entry.forceActiveFocus(Qt.MouseFocusReason)
        }
        text: entry.activeFocus ? qsTr("Type the phrase above") : qsTr("Click to start typing")
        font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
    }
}
