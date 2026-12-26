import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

ItemDelegate {
    id: row
    required property string glyph
    property bool divider: true
    property color ink: theme.accent
    property color labelColor: Window.window.textPrimary
    font.pixelSize: Typography.scaled(16, backend.fontSizePercent, Window.window)
    Layout.fillWidth: true
    Layout.minimumHeight: 43
    horizontalPadding: width < 230 ? 8 : 12
    verticalPadding: 10
    hoverEnabled: true
    Accessible.name: text
    Keys.onReturnPressed: click()
    ClickCursor {}
    background: Rectangle {
        radius: 10
        color: row.down ? Qt.alpha(theme.accent, 0.16)
            : row.hovered || row.visualFocus ? Qt.alpha(theme.accent, 0.08) : "transparent"
        border.color: row.visualFocus ? theme.accent : "transparent"
        Rectangle {
            visible: row.divider && !row.visualFocus
            x: row.horizontalPadding
            width: parent.width - 2 * row.horizontalPadding
            height: 1
            color: "#38383f"
        }
    }
    contentItem: RowLayout {
        spacing: row.width < 230 ? 6 : 10
        opacity: row.enabled ? 1 : 0.45
        ControlsImpl.IconImage {
            source: "qrc:/icons/" + row.glyph + ".svg"
            sourceSize: Qt.size(17, 17)
            color: row.ink
        }
        Label {
            Layout.fillWidth: true
            text: row.text
            color: row.labelColor
            font: row.font
            wrapMode: Text.Wrap
        }
        ControlsImpl.IconImage {
            source: "qrc:/icons/chevron-right.svg"
            sourceSize: Qt.size(15, 15)
            color: "#c9c9d2"
            mirror: Qt.application.layoutDirection === Qt.RightToLeft
        }
    }
}
