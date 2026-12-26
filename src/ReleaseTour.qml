import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQuick.Controls.impl as ControlsImpl
import "Typography.js" as Typography

ColumnLayout {
    id: tour
    required property string title
    required property string markdown
    required property bool motionEnabled
    signal finished()
    property int index: 0
    readonly property var pages: markdown.trim().split(/\n(?=- )/).map(line => {
        const match = line.match(/^- \*\*([^*]+)\*\*\s+([\s\S]+)$/)
        return match ? { heading: match[1], body: match[2], original: line.slice(2) }
                     : { heading: "", body: line.replace(/^- /, "") }
    })
    readonly property var page: pages[index] ?? pages[0]
    spacing: 8

    function restart() {
        index = 0
        scroll.contentItem.contentY = 0
    }

    function advance() {
        if (index + 1 < pages.length) ++index
        else finished()
    }

    onIndexChanged: {
        scroll.contentItem.contentY = 0
        if (motionEnabled) fade.restart()
    }
    NumberAnimation {
        id: fade
        target: scroll
        property: "opacity"
        from: 0.45
        to: 1
        duration: 160
    }
    Keys.onLeftPressed: if (index > 0) --index
    Keys.onRightPressed: if (index + 1 < pages.length) ++index

    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: tour.title
            font.pixelSize: Typography.scaled(18, backend.fontSizePercent, Window.window)
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        ActionIcon {
            glyph: "clear"
            ink: Window.window?.textSecondary ?? palette.placeholderText
            text: qsTr("Close")
            onClicked: tour.finished()
        }
    }

    ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        clip: true
        contentWidth: availableWidth
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: scroll.availableWidth - 12
            x: 6
            height: Math.max(implicitHeight, scroll.availableHeight)
            spacing: 12
            Item { Layout.fillHeight: true }
            ControlsImpl.IconImage {
                objectName: "tourEmblem"
                Layout.alignment: Qt.AlignHCenter
                visible: !!demo.emblem
                source: demo.emblem ? "qrc:/icons/" + demo.emblem + ".svg" : ""
                sourceSize: Qt.size(52, 52)
                color: demo.emblem === "lexicon" ? "transparent" : theme.accent
            }
            Label {
                visible: demo.visible || !!demo.emblem
                Layout.fillWidth: true
                text: tour.page.heading
                textFormat: Text.PlainText
                font.pixelSize: Typography.scaled(22, backend.fontSizePercent, Window.window)
                font.bold: true
                color: theme.accent
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }
            Label {
                Layout.fillWidth: true
                visible: !demo.comparison
                text: demo.emblem === "bug" ? tour.page.body.replace(/^  - /gm, "- ")
                    : demo.visible || demo.emblem ? tour.page.body : tour.page.original ?? tour.page.body
                textFormat: Text.MarkdownText
                color: Window.window?.textPrimary ?? palette.windowText
                font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                horizontalAlignment: demo.visible || (!!demo.emblem && demo.emblem !== "bug")
                    ? Text.AlignHCenter : Text.AlignLeft
                wrapMode: Text.Wrap
            }
            ReleaseDemo {
                id: demo
                Layout.fillWidth: true
                heading: tour.page.heading
                body: tour.page.body
                motionEnabled: tour.motionEnabled
            }
            Item { Layout.fillHeight: true }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Button {
            visible: tour.pages.length > 1
            enabled: tour.index > 0
            text: qsTr("Previous")
            flat: true
            horizontalPadding: 8
            onClicked: --tour.index
            ClickCursor {}
        }
        Item {
            Layout.fillWidth: true
            implicitHeight: 12
            Row {
                id: progress
                objectName: "tourProgress"
                anchors.centerIn: parent
                visible: tour.pages.length > 1
                scale: Math.min(1, parent.width / Math.max(1, implicitWidth))
                spacing: 6
                Accessible.role: Accessible.StaticText
                Accessible.name: qsTr("Page %1 of %2").arg(tour.index + 1).arg(tour.pages.length)
                Repeater {
                    model: tour.pages.length
                    Rectangle {
                        required property int index
                        readonly property bool current: index === tour.index
                        height: 6
                        width: current ? 16 : height
                        radius: height / 2
                        color: current ? theme.accent : Qt.alpha(Window.window?.textSecondary ?? demo.palette.placeholderText, 0.4)
                        Behavior on width {
                            enabled: tour.motionEnabled
                            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
        Button {
            Material.foreground: theme.accent
            text: tour.index + 1 < tour.pages.length ? qsTr("Next") : qsTr("Done")
            onClicked: tour.advance()
            ClickCursor {}
        }
    }
}
