import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

Label {
    Layout.fillWidth: true
    font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
    color: "#c9c9d2"
    wrapMode: Text.Wrap
    textFormat: Text.PlainText
}
