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
        names = backend.sentenceSources()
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
                                                 start: timeline.stamp(item.created) })
            })
            timeline.loading = false
        }
    }

    readonly property var filtered: {
        const query = search.text.trim().toLocaleLowerCase()
        return rows.filter(row => (!missing.checked || !row.source)
            && (!query || row.stamp.includes(query) || row.start.includes(query)
                || row.word.toLocaleLowerCase().includes(query)
                || row.sentence.toLocaleLowerCase().includes(query)
                || row.source.toLocaleLowerCase().includes(query)))
    }

    contentItem: ColumnLayout {
        spacing: 6
        Label {
            Layout.fillWidth: true
            visible: timeline.height > 380
            text: qsTr("Local time, newest first. For older sentences, the earliest known word update is an estimate. Changing a source updates every identical sentence.")
            font.pixelSize: timeline.bodySize - 1
            color: timeline.hostWindow?.textSecondary ?? palette.placeholderText
            wrapMode: Text.Wrap
        }
        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: search
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                placeholderText: width < 360 ? qsTr("Date or text") : qsTr("Date (YYYY-MM-DD), word, sentence or source")
                Accessible.name: placeholderText
                onTextChanged: list.positionViewAtBeginning()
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
            CheckBox {
                id: missing
                text: qsTr("Missing source")
                onToggled: list.positionViewAtBeginning()
                ClickCursor {}
            }
            Item { Layout.fillWidth: true }
            Label {
                text: timeline.loading ? qsTr("Loading…") : qsTr("%L1").arg(timeline.filtered.length)
                color: theme.accent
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
                color: "#222228"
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
                    model: timeline.names.concat(["-"])
                    currentIndex: card.modelData.source ? timeline.names.indexOf(card.modelData.source)
                                                       : timeline.names.length
                    enabled: !timeline.loading
                    markSelection: true
                    onActivated: index => {
                        const row = card.modelData
                        const name = timeline.names[index] ?? ""
                        if (name === row.source)
                            return
                        timeline.sourceChanging()
                        if (!backend.reviseSentence(row.word, row.part, row.definition,
                                                    row.sentence, row.sentence, name)) {
                            timeline.refresh()
                            timeline.error = qsTr("Could not update the source. Please try again.")
                            return
                        }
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
