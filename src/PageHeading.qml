import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

RowLayout {
    id: heading
    required property string title
    required property string page
    readonly property bool desktop: !!Window.window?.pageWidth
    readonly property int iconSize: desktop ? Typography.scaled(22, backend.fontSizePercent, Window.window) : 24
    spacing: desktop ? 10 : 8

    Image {
        source: "qrc:/icons/" + heading.page + ".svg"
        Layout.preferredWidth: heading.iconSize
        Layout.preferredHeight: heading.iconSize
    }

    Label {
        Layout.fillWidth: true
        text: heading.title
        font.pixelSize: Typography.scaled(heading.desktop ? 26 : 24, backend.fontSizePercent, Window.window)
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap
    }
}
