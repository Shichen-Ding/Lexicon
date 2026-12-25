import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

Column {
    id: dashboard
    objectName: "dashboardPage"
    required property NotebookView wordbook
    spacing: 16

    readonly property int labelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
    readonly property int sentenceTotal: {
        let total = 0
        for (const count of wordbook.sentenceCounts.values())
            total += count
        return total
    }
    readonly property int activeDays: Object.keys(backend.activityCounts).length

    PageHeading {
        width: parent.width
        page: "dashboard"
        title: qsTr("Dashboard")
    }

    Grid {
        id: cards
        objectName: "dashboardCards"
        width: parent.width
        spacing: 10
        columns: width >= 4 * (dashboard.labelSize * 9 + 10) ? 4
            : width >= 2 * (dashboard.labelSize * 8 + 10) ? 2 : 1

        Repeater {
            model: [
                { label: qsTr("Vocabulary"), count: dashboard.wordbook.savedEntries.length, icon: "wordbook" },
                { label: qsTr("Sentences"), count: dashboard.sentenceTotal, icon: "notepad" },
                { label: qsTr("Gold words"), count: dashboard.wordbook.goldCount, icon: "trophy" },
                { label: qsTr("Active days"), count: dashboard.activeDays, icon: "calendar" }
            ]

            delegate: Rectangle {
                required property var modelData
                width: (cards.width - cards.spacing * (cards.columns - 1)) / cards.columns
                height: content.height + 28
                radius: theme.radius
                color: win.surfaceColor
                Accessible.role: Accessible.StaticText
                Accessible.name: qsTr("%1, %2").arg(modelData.label).arg(number.text)

                Column {
                    id: content
                    x: 14
                    y: 14
                    width: parent.width - 28
                    spacing: 8

                    Image {
                        source: "qrc:/icons/" + modelData.icon + ".svg"
                        sourceSize: Qt.size(19, 19)
                        opacity: 0.85
                    }
                    Text {
                        id: number
                        width: parent.width
                        text: modelData.count.toLocaleString(Qt.locale(), "f", 0)
                        color: modelData.icon === "trophy" ? "#f7d77b" : win.textPrimary
                        font.pixelSize: dashboard.labelSize * 2
                        font.bold: true
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 10
                        Accessible.ignored: true
                    }
                    Text {
                        width: parent.width
                        text: modelData.label
                        color: win.textSecondary
                        font.pixelSize: dashboard.labelSize
                        wrapMode: Text.Wrap
                        Accessible.ignored: true
                    }
                }
            }
        }
    }

    Label {
        width: parent.width
        text: qsTr("Active days count each date you added or updated a word in your current Wordbook.")
        color: win.textSecondary
        font.pixelSize: dashboard.labelSize - 1
        wrapMode: Text.Wrap
    }
}
