import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

RowLayout {
    id: heading
    required property string title
    required property string page
    readonly property bool desktop: !!Window.window?.pageWidth
    spacing: 8

    Image {
        visible: !heading.desktop
        source: "qrc:/icons/" + heading.page + ".svg"
        Layout.preferredWidth: 24
        Layout.preferredHeight: 24
    }

    Label {
        id: titleLabel
        Layout.fillWidth: true
        text: heading.title
        font.pixelSize: Typography.scaled(24, backend.fontSizePercent, Window.window)
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap

        Binding {
            target: titleLabel
            property: "color"
            when: heading.desktop && (heading.page === "dictionary" || heading.page === "wordbook")
            value: theme.accent
        }
    }
}
