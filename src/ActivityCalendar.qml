import QtQuick
import QtQuick.Controls
import "Typography.js" as Typography

Column {
    id: calendar
    spacing: 14

    readonly property int weekCount: 53
    readonly property int cellSize: 10
    readonly property int cellStep: 13
    readonly property int monthHeight: 20
    readonly property int weekdayWidth: 34
    property date today: new Date()
    property string selectedDay: ""
    readonly property string todayKey: dayKey(today)
    readonly property var counts: visible ? backend.activityCounts : ({})
    readonly property var days: visible ? buildDays(todayKey, counts) : []
    readonly property int total: days.reduce((sum, day) => sum + day.count, 0)

    function dayKey(date) {
        return Qt.formatDate(date, "yyyy-MM-dd")
    }

    function buildDays(endKey, counts) {
        const date = new Date(Number(endKey.slice(0, 4)), Number(endKey.slice(5, 7)) - 1,
                              Number(endKey.slice(8, 10)), 12)
        date.setDate(date.getDate() - 7 * (weekCount - 1) - (date.getDay() + 6) % 7)
        const cells = []
        let previousMonth = -1
        for (let i = 0; i < weekCount * 7; ++i) {
            const key = dayKey(date)
            if (key > endKey)
                break
            const month = date.getMonth()
            const monthLabel = month !== previousMonth && (i > 0 || date.getDate() <= 21)
                ? Qt.formatDate(date, "MMM") : ""
            cells.push({ label: Qt.locale().toString(date, Locale.LongFormat),
                         count: counts[key] || 0, month: monthLabel })
            previousMonth = month
            date.setDate(date.getDate() + 1)
        }
        return cells
    }

    function level(count) {
        if (count === 0) return 0
        if (count < 10) return 1
        if (count < 50) return 2
        if (count < 100) return 3
        if (count <= 200) return 4
        return 5
    }

    function shade(level) {
        return Qt.alpha(theme.accent, [0.09, 0.28, 0.46, 0.64, 0.82, 1][level])
    }

    function showLatest() {
        graph.contentX = Math.max(0, graph.contentWidth - graph.width)
    }

    onVisibleChanged: if (visible) Qt.callLater(showLatest)

    Timer {
        interval: 60000
        running: calendar.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: calendar.today = new Date()
    }

    PageHeading {
        width: parent.width
        page: "calendar"
        title: qsTr("Activity Calendar")
    }

    Label {
        width: parent.width
        text: qsTr("%1 word records or updates in the last 53 weeks")
            .arg(Typography.emphasizedNumber(lexiconCountDigitFamily, calendar.total))
        textFormat: Text.StyledText
        wrapMode: Text.Wrap
        font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
    }

    Item {
        width: parent.width
        height: calendar.monthHeight + 7 * calendar.cellStep + 14

        Repeater {
            model: [qsTr("Mon"), qsTr("Wed"), qsTr("Fri")]

            Label {
                required property int index
                required property string modelData
                text: modelData
                y: calendar.monthHeight + index * 2 * calendar.cellStep
                font.pixelSize: Window.window?.pageWidth ? 12 : 10
                opacity: 0.82
            }
        }

        Flickable {
            id: graph
            x: calendar.weekdayWidth
            width: Math.max(0, parent.width - x)
            height: parent.height
            contentWidth: calendar.weekCount * calendar.cellStep
            contentHeight: height
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            onWidthChanged: calendar.showLatest()
            ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }

            // Only one day can be hovered at a time.
            property Item hoveredCell: null
            HoverTip {
                parent: graph.hoveredCell ?? graph
                visible: !!graph.hoveredCell && !graph.moving
                text: graph.hoveredCell?.description ?? ""
            }

            Repeater {
                model: calendar.days

                Rectangle {
                    id: cell
                    required property int index
                    required property var modelData
                    x: Math.floor(index / 7) * calendar.cellStep
                    y: calendar.monthHeight + (index % 7) * calendar.cellStep
                    width: calendar.cellSize
                    height: calendar.cellSize
                    radius: 2
                    color: calendar.shade(calendar.level(modelData.count))
                    readonly property string description: qsTr("%1 · %2 words").arg(modelData.label)
                        .arg(Typography.emphasizedNumber(lexiconCountDigitFamily, modelData.count))

                    Loader {
                        y: -cell.y
                        active: !!cell.modelData.month
                        sourceComponent: Label {
                            text: cell.modelData.month
                            font.pixelSize: Window.window?.pageWidth ? 12 : 10
                            opacity: 0.82
                        }
                    }

                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered)
                                graph.hoveredCell = cell
                            else if (graph.hoveredCell === cell)
                                graph.hoveredCell = null
                        }
                    }
                    TapHandler { onTapped: calendar.selectedDay = cell.description }
                }
            }
        }
    }

    Label {
        width: parent.width
        text: calendar.selectedDay
        textFormat: Text.StyledText
        visible: text.length > 0
        wrapMode: Text.Wrap
    }

    Row {
        spacing: 5

        Label { text: qsTr("Less"); font.pixelSize: 11 }

        Repeater {
            model: ["0", "1–9", "10–49", "50–99", "100–200", "201+"]

            Rectangle {
                required property int index
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                width: calendar.cellSize
                height: calendar.cellSize
                radius: 2
                color: calendar.shade(index)
                HoverHandler { id: levelHover }
                HoverTip {
                    visible: levelHover.hovered
                    text: qsTr("%1 words per day").arg(parent.modelData)
                }
            }
        }

        Label { text: qsTr("More"); font.pixelSize: 11 }
    }
}
