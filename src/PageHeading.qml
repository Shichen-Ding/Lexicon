import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

RowLayout {
    id: heading
    required property string title
    required property string page
    property int titleSize: 24
    readonly property bool desktop: !!Window.window?.pageWidth
    spacing: 8

    Image {
        visible: !heading.desktop
        source: "qrc:/icons/" + heading.page + ".svg"
        Layout.preferredWidth: 24
        Layout.preferredHeight: 24
    }

    Label {
        Layout.fillWidth: true
        text: heading.title
        font.pixelSize: Typography.scaled(heading.titleSize, backend.fontSizePercent, Window.window)
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap
    }
}
