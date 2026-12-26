import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Typography.js" as Typography

Dialog {
    id: timeline
    objectName: "sentenceTimeline"
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(760, parent.width - 24)
    height: Math.min(720, parent.height - 24)
    readonly property var hostWindow: parent?.Window.window
    title: qsTr("Sentence timeline")
    modal: true
    background: Rectangle {
        color: timeline.hostWindow?.surfaceColor ?? timeline.palette.window
        border.color: timeline.hostWindow?.lineColor ?? timeline.palette.mid
        radius: Math.max(12, Math.min(18, theme.radius))
    }
    standardButtons: Dialog.Close
    signal sourceChanging()
    property var rows: []
    property var names: []
    property bool loading: false
    property int skipped: 0
    property string error: ""
    readonly property int bodySize: Typography.scaled(14, backend.fontSizePercent, timeline.hostWindow)

    function stamp(date) {
        return date && !isNaN(date.getTime()) ? Qt.formatDateTime(date, "yyyy-MM-dd HH:mm:ss") : ""
    }
    function refresh() {
        loading = true
        error = ""
        revision = backend.refreshTimelineRevision()
        if (!revision)
            error = qsTr("Could not verify the Wordbook. Bulk editing is unavailable.")
        const selected = prior
        const index = scope.currentIndex
        names = backend.sentenceSources()
        const archived = backend.archivedSentenceSources()
        activeNames = names.filter(name => !archived.includes(name))
        scope.currentIndex = index < 2 ? Math.max(0, index) : names.includes(selected) ? names.indexOf(selected) + 2 : 0
        backend.loadSentenceTimeline()
    }
    onOpened: refresh()
    onClosed: {
        rows = []
        names = []
        search.clear()
    }
    Connections {
        target: backend
        function onSentenceTimelineReady(items, unreadable) {
            if (!timeline.visible)
                return
            timeline.skipped = unreadable
            timeline.rows = items.map(item => {
                return Object.assign({}, item, { stamp: timeline.stamp(item.time),
                                                 update: timeline.stamp(item.updated),
                                                 start: timeline.stamp(item.created) })
            })
            timeline.loading = false
        }
    }

    property string revision
    property var activeNames: []
    property date day: new Date()
    readonly property string dateKey: Qt.formatDate(day, "yyyy-MM-dd")
    readonly property string field: ["stamp", "start", "update"][basis.currentIndex] ?? "stamp"
    readonly property string prior: scope.currentIndex >= 2 ? scope.currentText : ""
    readonly property bool narrow: availableWidth < 490

    readonly property var ordered: rows.slice().sort((a, b) => {
        const left = a[field], right = b[field]
        return left === right ? 0 : left < right ? 1 : -1
    })
    readonly property var filtered: {
        const query = search.text.trim().toLocaleLowerCase()
        const mode = comparison.currentIndex
        const key = dateKey
        const sourceIndex = scope.currentIndex
        const name = prior
        return ordered.filter(row => {
            const date = row[field].slice(0, 10)
            if (mode > 0 && (!date || (mode === 1 && date !== key)
                || (mode === 2 && date <= key) || (mode === 3 && date >= key)
                || (mode === 4 && date < key)))
                return false
            return (sourceIndex <= 0 || row.source === name)
                && (!query || row.word.toLocaleLowerCase().includes(query)
                    || row.sentence.toLocaleLowerCase().includes(query)
                    || row.source.toLocaleLowerCase().includes(query))
        })
    }
    onFilteredChanged: list.positionViewAtBeginning()

    function reviewChanges() {
        const matches = filtered.filter(row => row.source === prior)
        const texts = new Set(matches.map(row => row.sentence))
        const copies = rows.filter(row => texts.has(row.sentence))
        review.texts = Array.from(texts)
        review.extra = copies.length - matches.length
        review.conflict = copies.some(row => row.source !== prior)
        review.estimates = field === "stamp" ? matches.filter(row => row.kind !== "sentence").length : 0
        review.options = activeNames.filter(name => name !== prior)
        destination.currentIndex = -1
        review.open()
    }

    component Choice: Dropdown {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: 38
        verticalPadding: 0
        menuWidth: Math.max(width, 190)
        markSelection: true
        font.pixelSize: timeline.bodySize
    }

    Dialog {
        id: calendar
        objectName: "timelineCalendar"
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: Math.min(344, parent.width - 16)
        height: Math.min(344, parent.height - 16)
        padding: 12
        property date month: new Date()
        onAboutToShow: month = timeline.day
        function shift(step) {
            month = new Date(month.getFullYear(), month.getMonth() + step, 1, 12)
        }
        contentItem: ColumnLayout {
            RowLayout {
                ToolButton {
                    text: "‹"
                    Accessible.name: qsTr("Previous month")
                    onClicked: calendar.shift(-1)
                    ClickCursor {}
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDate(calendar.month, "MMMM yyyy")
                    font.bold: true
                }
                ToolButton {
                    text: "›"
                    Accessible.name: qsTr("Next month")
                    onClicked: calendar.shift(1)
                    ClickCursor {}
                }
            }
            DayOfWeekRow { Layout.fillWidth: true }
            MonthGrid {
                Layout.fillWidth: true
                Layout.fillHeight: true
                month: calendar.month.getMonth()
                year: calendar.month.getFullYear()
                delegate: Button {
                    required property var model
                    flat: true
                    padding: 0
                    horizontalPadding: 0
                    verticalPadding: 0
                    text: model.day
                    highlighted: Qt.formatDate(model.date, "yyyy-MM-dd") === timeline.dateKey
                    opacity: model.month === calendar.month.getMonth() ? 1 : 0.55
                    Accessible.name: Qt.formatDate(model.date, "yyyy-MM-dd")
                    onClicked: {
                        timeline.day = model.date
                        if (comparison.currentIndex === 0)
                            comparison.currentIndex = 1
                        calendar.close()
                    }
                    ClickCursor {}
                }
            }
        }
    }

    Dialog {
        id: review
        objectName: "timelineReview"
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: Math.min(440, parent.width - 24)
        title: timeline.prior ? qsTr("Replace source") : qsTr("Label missing sources")
        property var texts: []
        property var options: []
        property int extra
        property int estimates
        property bool conflict
        standardButtons: Dialog.Apply | Dialog.Cancel
        onAboutToShow: standardButton(Dialog.Apply).enabled = Qt.binding(() =>
            !review.conflict && review.texts.length > 0 && destination.currentIndex >= 0
            && timeline.revision.length > 0)
        onApplied: {
            const name = destination.currentText
            timeline.sourceChanging()
            const ok = backend.assignTimelineSource(texts, timeline.prior, name, timeline.revision)
            close()
            timeline.refresh()
            if (!ok)
                timeline.error = qsTr("No changes saved. Check the refreshed sentences and try again.")
        }
        contentItem: ColumnLayout {
            spacing: 10
            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: !review.texts.length ? qsTr("No missing sources in these results.")
                    : review.conflict ? qsTr("Identical sentences have different labels. Review them individually first.")
                    : basis.currentText + " · " + comparison.currentText
                        + (comparison.currentIndex ? " " + timeline.dateKey : "")
                        + "\n" + qsTr("Unique sentences: %L1 · Current source: %2").arg(review.texts.length)
                        .arg(timeline.prior || qsTr("Missing source"))
                        + (review.extra ? "\n" + qsTr("Identical copies outside the filter will also change: %L1").arg(review.extra) : "")
                        + (review.estimates ? "\n" + qsTr("Matches with estimated dates: %L1").arg(review.estimates) : "")
            }
            Choice {
                id: destination
                objectName: "timelineDestination"
                visible: !review.conflict && review.texts.length > 0
                model: review.options
                enabled: count > 0
                displayText: !count ? qsTr("No other active sources")
                    : currentIndex < 0 ? qsTr("Choose a source") : currentText
                Accessible.name: qsTr("New source")
            }
            Label {
                Layout.fillWidth: true
                visible: destination.visible && destination.enabled
                wrapMode: Text.Wrap
                text: qsTr("Lexicon will back up your Wordbook before applying changes.")
                color: timeline.hostWindow?.textSecondary ?? palette.placeholderText
            }
        }
    }

    contentItem: ColumnLayout {
        spacing: 6
        Label {
            Layout.fillWidth: true
            visible: timeline.height > 490
            text: qsTr("Local time, newest first. Older sentence dates are estimated from word updates.")
            font.pixelSize: timeline.bodySize - 1
            color: timeline.hostWindow?.textSecondary ?? palette.placeholderText
            wrapMode: Text.Wrap
        }
        GridLayout {
            Layout.fillWidth: true
            columns: timeline.narrow ? 2 : 3
            Choice {
                id: basis
                objectName: "timelineBasis"
                Layout.columnSpan: timeline.narrow ? 2 : 1
                Layout.preferredWidth: 220
                model: [qsTr("Sentence saved"), qsTr("Word created"), qsTr("Word updated")]
                Accessible.name: qsTr("Time to filter and sort by")
            }
            Choice {
                id: comparison
                objectName: "timelineComparison"
                Layout.preferredWidth: 140
                model: [qsTr("All dates"), qsTr("On"), qsTr("After"), qsTr("Before"), qsTr("From")]
                Accessible.name: qsTr("Date condition")
            }
            Button {
                Layout.fillWidth: true
                Layout.preferredWidth: 164
                Layout.minimumWidth: 0
                Layout.preferredHeight: 38
                flat: true
                text: comparison.currentIndex ? timeline.dateKey : qsTr("Pick date")
                icon.source: width >= 145 ? "qrc:/icons/calendar.svg" : ""
                objectName: "timelinePickDate"
                onClicked: calendar.open()
                ClickCursor {}
            }
        }
        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: search
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                placeholderText: qsTr("Word, sentence or source")
                Accessible.name: placeholderText
            }
            ToolButton {
                icon.source: "qrc:/icons/update.svg"
                Accessible.name: qsTr("Refresh timeline")
                enabled: !timeline.loading
                onClicked: timeline.refresh()
                ClickCursor {}
            }
        }
        RowLayout {
            Choice {
                id: scope
                objectName: "timelineScope"
                model: [qsTr("All sources"), qsTr("Missing source")].concat(timeline.names)
                Accessible.name: qsTr("Filter by source")
            }
            Label {
                text: timeline.loading ? qsTr("…") : qsTr("%L1").arg(timeline.filtered.length)
                color: theme.accent
            }
            Button {
                objectName: "timelineBulk"
                text: timeline.narrow ? qsTr("Bulk edit") : timeline.prior ? qsTr("Replace source") : qsTr("Label missing")
                enabled: !timeline.loading && timeline.revision.length > 0 && timeline.filtered.length > 0
                onClicked: timeline.reviewChanges()
                ClickCursor {}
            }
        }
        Label {
            Layout.fillWidth: true
            visible: text.length > 0
            text: timeline.error || (timeline.skipped ? qsTr("Unreadable backups skipped: %1").arg(timeline.skipped) : "")
            wrapMode: Text.Wrap
        }
        ListView {
            id: list
            objectName: "timelineList"
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: timeline.filtered
            clip: true
            reuseItems: true
            spacing: 8
            ScrollBar.vertical: ScrollBar {}
            Label {
                anchors.centerIn: parent
                visible: !list.count && !timeline.loading
                text: qsTr("No matching sentences")
            }
            delegate: Rectangle {
                id: card
                required property var modelData
                width: list.width - 12
                height: details.implicitHeight + 22
                radius: 10
                color: Qt.tint(timeline.palette.window, Qt.alpha(timeline.palette.windowText, 0.05))
                ColumnLayout {
                    id: details
                    x: 12
                    y: 11
                    width: parent.width - 24
                    spacing: 5
                    Label {
                        Layout.fillWidth: true
                        Layout.rightMargin: details.width >= 450 ? 234 : 0
                        text: card.modelData.word
                        textFormat: Text.PlainText
                        font.pixelSize: timeline.bodySize + 2
                        font.bold: true
                        color: theme.accent
                        wrapMode: Text.Wrap
                    }
                    Label {
                        Layout.fillWidth: true
                        Layout.rightMargin: details.width >= 450 ? 234 : 0
                        font.pixelSize: timeline.bodySize - 1
                        text: {
                            const row = card.modelData
                            if (timeline.field !== "stamp") {
                                const label = timeline.field === "start" ? qsTr("Word created") : qsTr("Word updated")
                                return label + " · " + (row[timeline.field] || qsTr("Time unknown"))
                            }
                            const kind = row.kind === "sentence" ? qsTr("Sentence saved")
                                : row.kind === "backup" ? qsTr("Word update in backup (estimate)")
                                : qsTr("Word update (estimate)")
                            const when = row.stamp ? kind + " · " + row.stamp : qsTr("Time unknown")
                            return when + (row.kind !== "sentence" && row.start && row.start !== row.stamp
                                ? "\n" + qsTr("Word created · %1").arg(row.start) : "")
                        }
                        color: timeline.hostWindow?.textSecondary ?? palette.placeholderText
                        wrapMode: Text.Wrap
                    }
                    Label {
                        Layout.fillWidth: true
                        text: card.modelData.sentence
                        textFormat: Text.PlainText
                        font.pixelSize: timeline.bodySize
                        wrapMode: Text.Wrap
                    }
                    Item {
                        visible: details.width < 450
                        Layout.preferredHeight: source.height
                    }
                }
                Dropdown {
                    id: source
                    width: Math.min(details.width, 220)
                    x: card.width - width - 12
                    y: details.width >= 450 ? 10 : card.height - height - 11
                    height: 38
                    verticalPadding: 0
                    Accessible.name: qsTr("Source for %1").arg(card.modelData.word)
                    model: timeline.activeNames.concat(["-"])
                    displayText: card.modelData.source || "-"
                    currentIndex: card.modelData.source ? timeline.activeNames.indexOf(card.modelData.source)
                                                       : timeline.activeNames.length
                    enabled: !timeline.loading
                    markSelection: true
                    onActivated: index => {
                        const row = card.modelData
                        const name = timeline.activeNames[index] ?? ""
                        if (name === row.source)
                            return
                        timeline.sourceChanging()
                        if (!backend.reviseSentence(row.word, row.part, row.definition,
                                                    row.sentence, row.sentence, name)) {
                            timeline.refresh()
                            timeline.error = qsTr("Could not update the source. Please try again.")
                            return
                        }
                        timeline.revision = backend.notebookRevision()
                        const position = list.contentY - list.originY
                        timeline.rows = timeline.rows.map(item => {
                            if (item.sentence === row.sentence)
                                item.source = name
                            return item
                        })
                        list.forceLayout()
                        list.contentY = list.originY + Math.min(position, Math.max(0, list.contentHeight - list.height))
                    }
                }
            }
        }
    }
}
