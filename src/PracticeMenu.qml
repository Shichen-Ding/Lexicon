import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import "Typography.js" as Typography

Column {
    id: menu
    required property var exercises
    signal chosen(string section)
    readonly property int goal: 15
    readonly property int recorded: backend.notebook.length
    readonly property bool matchUnlocked: recorded >= goal
    spacing: 16

    Rectangle {
        id: lock
        objectName: "meaningMatchLock"
        visible: !menu.matchUnlocked
        width: parent.width
        implicitHeight: details.implicitHeight + 26
        radius: Window.window.searchRadius
        color: Window.window.surfaceColor
        Accessible.role: Accessible.StaticText
        Accessible.name: qsTr("Meaning Match locked. %1. %2").arg(requirement.text).arg(count.text)

        RowLayout {
            id: details
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 14
            ControlsImpl.IconImage {
                source: "qrc:/icons/lock.svg"
                sourceSize: Qt.size(20, 20)
                color: Qt.alpha(Window.window.textSecondary, 0.7)
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 7
                Label {
                    id: requirement
                    Layout.fillWidth: true
                    text: qsTr("Record sentences for %1 distinct words").arg(menu.goal)
                    font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                    color: Window.window.textSecondary
                    wrapMode: Text.Wrap
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Qt.alpha(Window.window.textSecondary, 0.16)
                    Rectangle {
                        width: parent.width * Math.min(1, menu.recorded / menu.goal)
                        height: parent.height
                        radius: parent.radius
                        color: Qt.alpha(Window.window.textSecondary, 0.65)
                    }
                }
            }
            Label {
                id: count
                objectName: "matchProgress"
                text: menu.recorded + "/" + menu.goal
                font: requirement.font
                color: Window.window.textSecondary
            }
        }
    }

    Repeater {
        model: menu.exercises
        delegate: ItemDelegate {
            id: option
            required property var modelData
            visible: modelData.id !== "match" || menu.matchUnlocked
            width: parent.width
            padding: 16
            hoverEnabled: true
            Accessible.name: modelData.title
            Accessible.description: modelData.description
            onClicked: menu.chosen(modelData.id)
            text: modelData.title
            Keys.onReturnPressed: click()
            ClickCursor {}

            background: Rectangle {
                radius: Window.window.searchRadius
                color: option.hovered || option.down || option.visualFocus
                    ? Qt.tint(Window.window.surfaceColor, Qt.alpha(theme.accent, 0.09))
                    : Window.window.surfaceColor
                border.color: option.visualFocus ? theme.accent : "transparent"
            }

            contentItem: RowLayout {
                spacing: 14
                ControlsImpl.IconImage {
                    source: "qrc:/icons/" + option.modelData.icon + ".svg"
                    sourceSize: Qt.size(22, 22)
                    color: theme.accent
                }
                Label {
                    Layout.fillWidth: true
                    text: option.modelData.title
                    font.pixelSize: Typography.scaled(17, backend.fontSizePercent, Window.window)
                    wrapMode: Text.Wrap
                }
                ControlsImpl.IconImage {
                    source: "qrc:/icons/chevron-right.svg"
                    sourceSize: Qt.size(17, 17)
                    color: Window.window.textSecondary
                    mirror: Qt.application.layoutDirection === Qt.RightToLeft
                }
            }
        }
    }
}
