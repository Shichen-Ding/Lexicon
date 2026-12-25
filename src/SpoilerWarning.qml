import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

ColumnLayout {
    id: warning
    signal declined()
    signal accepted()
    spacing: 12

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
    CenteredText {
        text: qsTr("Proceed at your own curiosity.")
    }

    Button {
        id: keep
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: Math.min(warning.width, Math.max(230, implicitWidth))
        text: qsTr("Keep the surprise")
        Material.foreground: Window.window.surfaceColor
        topInset: 0
        bottomInset: 0
        background: Rectangle {
            implicitHeight: 48
            radius: height / 2
            color: keep.down ? Qt.darker(theme.accent, 1.12)
                : keep.hovered ? Qt.lighter(theme.accent, 1.07) : theme.accent
            border.width: keep.visualFocus ? 2 : 0
            border.color: Window.window.textPrimary
        }
        onClicked: warning.declined()
        Keys.onReturnPressed: click()
        ClickCursor {}
    }
    Button {
        Layout.alignment: Qt.AlignHCenter
        text: qsTr("Reveal spoilers")
        flat: true
        Material.foreground: theme.accent
        onClicked: warning.accepted()
        Keys.onReturnPressed: click()
        ClickCursor {}
    }
}
