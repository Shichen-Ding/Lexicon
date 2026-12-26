import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Controls.Material
import QtQuick.Dialogs
import QtQuick.Effects
import QtQuick.Layouts
import "Frequency.js" as Frequency
import "Typography.js" as Typography

Column {
    id: notebook
    required property QtObject sentenceEditors
    required property NavigationModel navigationModel
    // Retain the test clock when the Developer settings loader closes.
    property var mascotTestTime: null
    property string selectedWord: ""
    property real viewportHeight: 0
    property int headingSearchGap: 16
    readonly property int sideBySideWidth: 490
    readonly property bool compact: width < sideBySideWidth
    readonly property int listWordSize: Typography.sectionLabelSize + 1
    readonly property color deleteColor: "#ff777e"
    signal lookupRequested(string word)
    signal previewRequested(string page)
    signal essayRequested()
    signal noticeRequested(string kind)
    signal wordLinkActivated(string word)
    signal familyRequested(string family)
    signal startFamilyRequested(string word)

    function confirmDelete(word) {
        deleteDialog.showFor(word)
    }

    property alias modelSettings: modelSettings
    readonly property bool settingsOpen: settingsDialog.visible
    readonly property bool wordNavigationAvailable: !order.activeFocus && !order.popup.visible && !searchFilters.visible

    function releaseToolbarFocusAt(item, position) {
        if (notebookSearch.activeFocus && !notebookSearch.contains(notebookSearch.mapFromItem(item, position)))
            notebookSearch.focus = false
        const popupContent = order.popup.visible ? order.popup.contentItem : null
        if (order.activeFocus && !order.contains(order.mapFromItem(item, position))
                && !(popupContent && popupContent.contains(popupContent.mapFromItem(item, position))))
            order.focus = false
    }

    property bool rapidNavigation: false

    function finishNavigation() {
        repeatWindow.stop()
        rapidNavigation = false
    }

    // Also settle if focus changes or the platform misses the release.
    Timer {
        id: repeatWindow
        interval: 140
        onTriggered: notebook.rapidNavigation = false
    }

    function isGoldWord(word) {
        const position = savedEntries.findIndex(item => item.word === word)
        return position >= 0 && sentenceCounts[position] >= goldThreshold
    }

    function openWord(word) {
        finishNavigation()
        if (goldOnly && !isGoldWord(word))
            goldOnly = false
        if (!matchingEntries.some(entry => entry.word === word))
            notebookSearch.clear()
        selectedWord = word
        backend.markNotebookWordOpened(word)
        Qt.callLater(wordList.reveal.showItem)
    }

    function stepWord(delta) {
        let next = wordList.selectionIndex
        if (next < 0 || (useGroupFolds && foldedGroups[listRows[next].groupKey]))
            next = delta > 0 ? -1 : listRows.length
        do {
            next += delta
            if (next < 0 || next >= listRows.length)
                return
        } while (useGroupFolds && foldedGroups[listRows[next].groupKey])

        rapidNavigation = repeatWindow.running
        repeatWindow.restart()
        selectedWord = listRows[next].word
        backend.markNotebookWordOpened(selectedWord)
        Qt.callLater(wordList.reveal.showItem)
    }

    function startPreview(page) {
        settingsDialog.close()
        previewRequested(page)
    }

    function openDeveloperSettings() {
        openSettings(settingsDialog.developerSection)
    }

    function openSettings(section) {
        if (section !== undefined)
            settingsDialog.section = section
        backend.clearSuggestions()
        settingsDialog.open()
    }

    readonly property bool sortByRarity: order.currentIndex === 3
    readonly property bool sortBySource: order.currentIndex === 5
    readonly property bool grouped: sortByRarity || sortBySource
    readonly property int groupNameInset: 24
    readonly property int groupHeadingHeight: 31
    readonly property int groupSectionGap: 16
    readonly property int groupSectionCount: grouped ? words.filter(item => item.sectionStart).length : 0
    property var foldedGroups: ({})
    // Section headings are unavailable in compact mode. Keep every matching
    // word reachable and restore the saved folds when the list returns.
    readonly property bool useGroupFolds: grouped && !compactNavigation
    readonly property var listRows: useGroupFolds
        ? words.filter(row => row.sectionStart || !foldedGroups[row.groupKey]) : words
    readonly property int visibleWordCount: useGroupFolds
        ? listRows.filter(row => !foldedGroups[row.groupKey]).length : listRows.length

    function toggleGroup(key) {
        const updated = Object.assign({}, foldedGroups)
        updated[key] = !updated[key]
        foldedGroups = updated
    }

    property int frequencyRevision: 0
    readonly property bool fetchingRarity: rarityLookup.nextIndex < savedEntries.length
        || rarityLookup.pendingWord.length > 0
    property string transferStatus: ""
    property bool searchWords: true
    property bool searchDefinitions: true
    property bool searchSentences: true
    property bool searchTags: true
    readonly property bool searchAllFields: searchWords && searchDefinitions && searchSentences && searchTags
    readonly property bool searchAnyField: searchWords || searchDefinitions || searchSentences || searchTags

    // List rows carry only the headword and its position in the current snapshot.
    property var savedEntries: []
    function fullEntry(row) {
        return row ? backend.notebookEntry(row.position) : null
    }
    property bool goldOnly: false
    readonly property int goldThreshold: 5

    property var sentenceIndex: ({ counts: {}, total: 0, gold: 0 })
    function indexSentences(entries) {
        const sizes = backend.notebookSentenceCounts()
        let total = 0
        let gold = 0
        for (let i = 0; i < entries.length; ++i) {
            const count = sizes[i]
            total += count
            if (count >= goldThreshold)
                ++gold
        }
        return { counts: sizes, total, gold }
    }
    readonly property var sentenceCounts: sentenceIndex.counts
    readonly property int goldCount: sentenceIndex.gold
    property int linkRevision: 0
    property int wordFormsFailures: 0

    readonly property string query: notebookSearch.text.trim()
    readonly property var searchPattern: query.length
        ? new RegExp(query.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"), "i") : null

    readonly property var textMatches: {
        savedEntries
        return backend.notebookMatches(query, searchDefinitions, searchSentences, searchTags)
    }

    function matchingText(entry) {
        if (!searchPattern)
            return ""
        const match = textMatches[entry.position]
        if (match)
            return match
        if (searchTags) {
            frequencyRevision
            const share = backend.wordFrequency(entry.word)
            if (share > 0 || Frequency.isPhrase(entry.word)) {
                const rarity = Frequency.label(Frequency.tier(entry.word, share))
                if (searchPattern.test(rarity))
                    return rarity
            }
        }
        return ""
    }

    function highlightedText(text) {
        const escape = value => value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\r?\n/g, "<br>")
        if (!searchPattern)
            return escape(text)

        const matches = new RegExp(searchPattern.source, "gi")
        let result = ""
        let offset = 0
        let match
        while ((match = matches.exec(text)) !== null) {
            result += escape(text.slice(offset, match.index))
            result += '<b><font color="#ffd37b">' + escape(match[0]) + '</font></b>'
            offset = matches.lastIndex
        }
        return result + escape(text.slice(offset))
    }

    function searchPreview(row) {
        if (!searchPattern)
            return ""
        const text = matchingText(row.sourceEntry ?? row)
        if (!text)
            return ""
        const start = Math.max(0, text.search(searchPattern) - 12)
        return (start ? "…" : "") + highlightedText(text.slice(start))
    }

    readonly property var matchingEntries: {
        const candidates = goldOnly
            ? savedEntries.filter(entry => sentenceCounts[entry.position] >= goldThreshold)
            : savedEntries
        return searchPattern
            ? candidates.filter(entry => (searchWords && searchPattern.test(entry.word)) || matchingText(entry))
            : candidates
    }
    // Size against the full layout, independent of which controls are visible.
    // In the stacked layout the card also needs room below the list.
    readonly property bool compactNavigation: wordPanels.height < browser.fullHeight
    readonly property bool sideBySide: !compact && !compactNavigation
    readonly property int wordListGap: 18
    readonly property real wordListWidth: Math.min(186, width * 0.32)

    function compareNames(a, b) {
        return a.toLocaleLowerCase().localeCompare(b.toLocaleLowerCase()) || a.localeCompare(b)
    }

    readonly property var creationDates: {
        savedEntries
        return order.currentIndex === 1 ? backend.notebookDates() : []
    }
    readonly property var primarySources: {
        savedEntries
        return sortBySource ? backend.notebookSources() : []
    }

    function sourceRows(entries) {
        const sources = primarySources
        const groups = new Map()
        const included = entries === savedEntries ? null : new Set(entries.map(row => row.position))
        for (const position of backend.notebookNameOrder()) {
            if (included && !included.has(position))
                continue
            const entry = savedEntries[position]
            const name = sources[position]
            if (!groups.has(name))
                groups.set(name, [])
            groups.get(name).push(entry)
        }
        const names = Array.from(groups.keys()).sort((a, b) =>
            !a ? 1 : !b ? -1 : compareNames(a, b))
        const rows = []
        for (const name of names) {
            const group = groups.get(name)
            const groupKey = "source:" + name
            group.forEach((entry, index) => rows.push({
                word: entry.word, sourceEntry: entry, groupKey: groupKey,
                sourceName: name || qsTr("Unspecified"), groupCount: group.length, sectionStart: index === 0
            }))
        }
        return rows
    }

    readonly property var words: {
        if (sortBySource)
            return sourceRows(matchingEntries)

        const entries = matchingEntries.slice()
        if (order.currentIndex === 1) {
            const dates = creationDates
            entries.sort((a, b) => dates[b.position].localeCompare(dates[a.position]))
        }

        if (order.currentIndex === 2)
            entries.sort((a, b) => a.word.toLocaleLowerCase().localeCompare(b.word.toLocaleLowerCase()))

        if (order.currentIndex === 4)
            entries.sort((a, b) => sentenceCounts[b.position] - sentenceCounts[a.position])

        if (sortByRarity) {
            frequencyRevision
            const tierCounts = []
            const ranked = entries.map(entry => {
                const share = backend.wordFrequency(entry.word)
                const tier = Frequency.tier(entry.word, share)
                tierCounts[tier] = (tierCounts[tier] || 0) + 1
                return { word: entry.word, sourceEntry: entry, share: share, tier: tier }
            })
            ranked.sort((a, b) => a.tier - b.tier || a.share - b.share
                || a.word.toLowerCase().localeCompare(b.word.toLowerCase()))
            return ranked.map((item, i) => ({
                word: item.word,
                sourceEntry: item.sourceEntry,
                groupKey: item.tier,
                groupCount: tierCounts[item.tier],
                sectionStart: i === 0 || ranked[i - 1].tier !== item.tier
            }))
        }

        return entries
    }

    readonly property var entry: fullEntry(matchingEntries.find(item =>
        item.word.toLowerCase() === selectedWord.toLowerCase())
        || matchingEntries.find(item => searchWords && query && item.word.toLowerCase() === query.toLowerCase())
        || (query && words.length ? matchingEntries.find(item => item.word === words[0].word)
                                  : matchingEntries[0]))

    function queueFrequencies() {
        rarityLookup.nextIndex = 0
        rarityLookup.schedule()
    }

    function refreshEntries(indices, sentencesChanged) {
        const entries = indices.length ? savedEntries.slice()
            : Array.from(backend.notebookWords(), (word, position) => ({ word, position }))
        // Replace changed rows so the selected card rebinds even when its
        // position and spelling have not changed.
        for (const position of indices)
            entries[position] = { word: entries[position].word, position }
        if (sentencesChanged)
            sentenceIndex = indexSentences(entries)
        savedEntries = entries
        if (!indices.length) {
            ++linkRevision
            queueFrequencies()
        }
    }

    // Let the Dictionary paint a committed sentence before updating an offscreen list.
    property bool deferListRefresh: false
    property var pendingRows: null
    function flushRows() {
        if (pendingRows === null)
            return
        const indices = pendingRows
        pendingRows = null
        refreshEntries(indices, true)
    }
    onDeferListRefreshChanged: if (!deferListRefresh) flushRows()
    Connections {
        target: notebook.pendingRows !== null ? notebook.Window.window : null
        function onFrameSwapped() { Qt.callLater(notebook.flushRows) }
    }

    Component.onCompleted: refreshEntries([], true)
    onVisibleChanged: if (!visible) finishNavigation()

    Connections {
        target: backend
        function onNotebookRowsChanged(indices, sentencesChanged) {
            if (notebook.deferListRefresh && sentencesChanged
                && notebook.sentenceEditors.activeAddition?.originalSentence === "") {
                notebook.pendingRows = notebook.pendingRows === null ? indices : []
            } else if (notebook.pendingRows !== null) {
                notebook.pendingRows = []
                notebook.flushRows()
            } else {
                notebook.refreshEntries(indices, sentencesChanged)
            }
        }
        function onWordFormsScanFinished(failures) {
            notebook.linkRevision++
            notebook.wordFormsFailures = failures
        }

        function onWordFrequencyChanged(word) {
            if (notebook.sortByRarity)
                notebook.frequencyRevision++
            if (word === rarityLookup.pendingWord) {
                rarityLookup.pendingWord = ""
                rarityLookup.schedule()
            }
        }
    }

    Timer {
        id: rarityLookup
        property int nextIndex: 0
        property string pendingWord: ""

        function schedule(delay = 350) {
            if (pendingWord.length || nextIndex >= notebook.savedEntries.length)
                return
            interval = delay
            restart()
        }

        onTriggered: {
            // Walk the existing array in bounded batches so cache hits yield to scrolling.
            const entries = notebook.savedEntries
            const end = Math.min(nextIndex + 128, entries.length)
            let i = nextIndex
            while (i < end) {
                const word = entries[i++].word
                if (backend.requestWordFrequency(word)) {
                    pendingWord = word.trim().replace(/\s+/g, " ").toLowerCase()
                    break
                }
            }
            nextIndex = i
            schedule(16)
        }
    }

    spacing: notebook.headingSearchGap

    PageHeading {
        width: notebook.width
        page: "wordbook"
        title: qsTr("Wordbook")
    }

    Item {
        width: notebook.width
        height: Math.max(0, notebook.viewportHeight - y)
        visible: notebook.savedEntries.length === 0

        Column {
            anchors.centerIn: parent
            spacing: 8

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 48
                height: 48
                source: "qrc:/icons/empty-box.svg"
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1
                    colorizationColor: theme.tintedGray("#9898a2", theme.accent)
                }
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Empty")
                color: "#9898a2"
                font.pixelSize: Typography.scaled(Typography.sectionLabelSize, backend.fontSizePercent, Window.window)
            }
        }
    }

    component SettingsCheckBox: CheckBox {
        id: checkBox
        ClickCursor {}

        indicator: Rectangle {
            x: checkBox.mirrored ? checkBox.width - width - checkBox.rightPadding
                : checkBox.leftPadding
            y: (checkBox.height - height) / 2
            implicitWidth: 19
            implicitHeight: 19
            radius: 2
            color: "transparent"
            border.color: checkBox.checked || checkBox.visualFocus ? theme.accent : "#9898a2"

            Canvas {
                anchors.centerIn: parent
                width: 11
                height: 11
                visible: checkBox.checked
                property color strokeColor: theme.accent
                onStrokeColorChanged: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    ctx.strokeStyle = strokeColor
                    ctx.lineWidth = 1.5
                    ctx.lineCap = "round"
                    ctx.beginPath()
                    ctx.moveTo(2, 2)
                    ctx.lineTo(9, 9)
                    ctx.moveTo(9, 2)
                    ctx.lineTo(2, 9)
                    ctx.stroke()
                }
            }
        }
    }

    component OptionLabel: Label {
        leftPadding: parent.mirrored ? 0 : parent.indicator.width + parent.spacing
        rightPadding: parent.mirrored ? parent.indicator.width + parent.spacing : 0
        text: parent.text
        font: parent.font
        color: parent.Material.foreground
        wrapMode: Text.Wrap
        verticalAlignment: Text.AlignVCenter
    }

    component SidebarHeading: Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }

    component SidebarOption: SettingsCheckBox {
        required property var modelData
        objectName: "sidebarOption-" + modelData.page
        Layout.fillWidth: true
        text: modelData.page === "calendar" && (!backend.calendarUnlocked || backend.calendarNotice)
            ? "???" : modelData.label
        Accessible.name: text === "???" ? qsTr("Locked feature") : text
        contentItem: OptionLabel {}
        checked: notebook.navigationModel.shown(modelData.page)
        enabled: !checked || notebook.navigationModel.visiblePages.length > 1
        onToggled: notebook.navigationModel.setVisible(modelData.page, checked)
    }

    component SettingsDivider: Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: 7
        // Allow for the layout spacing and the heading’s top bearing.
        Layout.bottomMargin: Math.max(0, 4 - parent.spacing)
        color: Window.window.lineColor
    }

    component RadioPreference: ColumnLayout {
        id: preference
        required property string title
        required property var options
        required property var value
        signal selected(var choice)
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: 1

        Label {
            Layout.fillWidth: true
            text: preference.title
            wrapMode: Text.Wrap
        }

        Flow {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 4

            Repeater {
                model: preference.options
                RadioButton {
                    required property var modelData
                    text: modelData.label
                    checked: preference.value === modelData.value
                    readonly property int columnWidth: Typography.scaled(112, backend.fontSizePercent, Window.window)
                    width: Math.min(parent.width, parent.width >= 3 * columnWidth + 8
                                    ? Math.max(implicitWidth, columnWidth) : implicitWidth)
                    contentItem: OptionLabel {}
                    verticalPadding: 6
                    Material.foreground: checked ? theme.accent : Window.window.textPrimary
                    Accessible.description: preference.title
                    onClicked: if (checked) preference.selected(modelData.value)
                    ClickCursor {}
                }
            }
        }
    }

    component SettingsNote: Label {
        Layout.fillWidth: true
        color: Window.window.textSecondary
        font.pixelSize: Typography.scaled(13, backend.fontSizePercent, Window.window)
        wrapMode: Text.Wrap
    }

    Dialog {
        id: settingsDialog
        objectName: "settingsDialog"
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(660, parent.width - 24)
        height: Math.min(518, parent.height - 24)
        background: Rectangle {
            color: "#17171b"
            border.color: "#363640"
            radius: Math.max(14, Math.min(18, theme.radius))
        }
        title: qsTr("Settings")
        modal: true
        standardButtons: Dialog.Close

        readonly property bool motionEnabled: backend.animationsEnabled
            && (Application.styleHints.accessibility?.motionPreference ?? 0) !== (Qt.MotionPreference?.ReducedMotion ?? 1)
        readonly property color navigationAccent: theme.accent

        property int section: 0
        readonly property int developerSection: 7
        property bool replayWarning: false
        readonly property bool warningVisible: section === developerSection && (replayWarning || !backend.spoilersRevealed)
        onClosed: replayWarning = false
        readonly property var sections: [
            { label: qsTr("Data & Sync"), icon: "cloud" },
            { label: qsTr("Shortcuts"), icon: "keyboard" },
            { label: qsTr("Appearance"), icon: "palette" },
            { label: qsTr("AI Model"), title: qsTr("Model settings"), icon: "robot" },
            { label: qsTr("Updates"), icon: "update" },
            { label: qsTr("Dictionaries"), icon: "dictionary" },
            { label: qsTr("Lab"), icon: "lab" },
            { label: qsTr("Developer"), icon: "developer" }
        ]
        onOpened: {
            settingsSections.itemAt(section)?.forceActiveFocus(Qt.OtherFocusReason)
            Qt.callLater(settingsReveal.showItem)
        }
        onSectionChanged: {
            if (section !== developerSection) replayWarning = false
            settingsPageHint.stop()
            settingsPage.contentItem.contentY = 0
            Qt.callLater(settingsReveal.showItem)
        }

        contentItem: RowLayout {
            spacing: 12

            ScrollView {
                id: settingsNavigation
                onHeightChanged: if (settingsDialog.opened) Qt.callLater(settingsReveal.showItem)
                clip: true
                Layout.preferredWidth: settingsDialog.width < 400 ? 122 : 162
                Layout.fillHeight: true
                contentWidth: availableWidth
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                Column {
                    id: settingsItems
                    width: settingsNavigation.availableWidth

                    Repeater {
                        id: settingsSections
                        model: settingsDialog.sections

                        ItemDelegate {
                            id: settingsItem
                            readonly property bool selected: index === settingsDialog.section
                            property color labelColor: selected ? settingsDialog.navigationAccent : "#e9e9ec"
                            ClickCursor {}
                            required property int index
                            required property var modelData
                            width: parent.width
                            text: modelData.label.replace(/&/g, "&&")
                            icon.source: modelData.icon ? "qrc:/icons/" + modelData.icon + ".svg" : ""
                            icon.color: selected ? settingsDialog.navigationAccent : theme.tintedGray("#b8b8c4", theme.accent)
                            Material.foreground: settingsItem.labelColor

                            Behavior on icon.color {
                                enabled: settingsDialog.motionEnabled
                                ColorAnimation { duration: 165; easing.type: Easing.OutCubic }
                            }

                            Behavior on labelColor {
                                enabled: settingsDialog.motionEnabled
                                ColorAnimation { duration: 165; easing.type: Easing.OutCubic }
                            }
                            icon.width: 18
                            icon.height: 18
                            spacing: 8
                            leftPadding: modelData.icon ? padding : padding + icon.width + spacing
                            Accessible.selected: selected
                            onClicked: {
                                settingsDialog.section = index
                                forceActiveFocus()
                            }

                            background: NavigationBackground {
                                id: settingsFill
                                implicitHeight: 44
                                radius: Math.max(8, Math.min(10, theme.radius))
                                motionEnabled: settingsDialog.motionEnabled
                                pressed: settingsItem.down
                                hoverActive: settingsItem.hovered || settingsItem.visualFocus
                                ink: settingsItem.Material.rippleColor
                                selected: settingsItem.selected
                                selectionInk: Qt.alpha(theme.accent, 0.16)

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: settingsFill.radius - anchors.margins
                                    color: "transparent"
                                    border.color: Qt.alpha(settingsDialog.navigationAccent, 0.55)
                                    opacity: settingsFill.selectionOpacity
                                }
                            }
                            Keys.onReturnPressed: clicked()
                            Keys.onUpPressed: step(-1)
                            Keys.onDownPressed: step(1)

                            function step(offset) {
                                const next = settingsSections.itemAt(index + offset)
                                if (next)
                                    next.clicked()
                            }
                        }
                    }
                }

                ListReveal {
                    id: settingsReveal
                    view: settingsNavigation.contentItem
                    item: settingsDialog.section < settingsSections.count
                        ? settingsSections.itemAt(settingsDialog.section) : null
                }
            }

            ScrollView {
                id: settingsPage
                font.pixelSize: Typography.scaled(15, backend.fontSizePercent, Window.window)
                font.weight: Font.Normal
                clip: true
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                ColumnLayout {
                    width: settingsPage.availableWidth
                    spacing: 8

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.warningVisible
                        active: settingsDialog.visible && visible
                        sourceComponent: SpoilerWarning {
                            onAccepted: {
                                if (settingsDialog.replayWarning)
                                    settingsDialog.replayWarning = false
                                else
                                    backend.revealSpoilers()
                                settingsPage.contentItem.contentY = 0
                                settingsSections.itemAt(settingsDialog.section)?.forceActiveFocus()
                            }
                        }
                    }

                    Label {
                        visible: !settingsDialog.warningVisible
                        Layout.fillWidth: true
                        text: {
                            const section = settingsDialog.sections[settingsDialog.section]
                            return section.title ?? section.label
                        }
                        font.pixelSize: Typography.scaled(20, backend.fontSizePercent, Window.window)
                        font.weight: Font.DemiBold
                        wrapMode: Text.Wrap
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.section === 6
                        active: settingsDialog.visible && visible
                        sourceComponent: ColumnLayout {
                            objectName: "labSettings"
                            spacing: 10
                            SettingsCaption {
                                text: qsTr("Try experimental features still in development.")
                            }
                            SidebarHeading { text: qsTr("Interface language") }
                            Dropdown {
                                objectName: "interfaceLanguage"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                Accessible.name: qsTr("Interface language")
                                textRole: "label"
                                valueRole: "code"
                                markSelection: true
                                model: [
                                    { label: qsTr("System"), code: "" },
                                    { label: "English", code: "en" },
                                    { label: "简体中文", code: "zh-CN" },
                                    { label: "繁體中文", code: "zh-TW" },
                                    { label: "日本語", code: "ja" }
                                ]
                                currentValue: backend.interfaceLanguage
                                onActivated: backend.interfaceLanguage = currentValue
                            }
                            SidebarHeading { text: qsTr("Sidebar") }
                            SettingsCard {
                                contentItem: ColumnLayout {
                                    spacing: 0
                                    Repeater {
                                        model: notebook.navigationModel.ordered.filter(item => item.experimental)
                                        SidebarOption {
                                            Layout.leftMargin: 6
                                            Layout.rightMargin: 6
                                        }
                                    }
                                }
                            }
                            SidebarHeading { text: qsTr("Tools") }
                            component LabAction: SettingsAction {
                                font: settingsPage.font
                                labelColor: settingsPage.Material.foreground
                            }
                            SettingsCard {
                                contentItem: ColumnLayout {
                                    spacing: 0
                                    LabAction {
                                        objectName: "openSentenceTimeline"
                                        divider: false
                                        glyph: "history"
                                        text: qsTr("Sentence timeline")
                                        onClicked: timelineLoader.active = true
                                    }
                                    LabAction {
                                        objectName: "openEssayGuidance"
                                        glyph: "edit"
                                        text: qsTr("Essay guidance")
                                        enabled: notebook.navigationModel.shown("practice")
                                        onClicked: {
                                            settingsDialog.close()
                                            notebook.essayRequested()
                                        }
                                    }
                                }
                            }
                            SettingsCaption {
                                visible: !notebook.navigationModel.shown("practice")
                                text: qsTr("Enable Practice in Appearance to open essay guidance.")
                            }
                            Loader {
                                id: timelineLoader
                                active: false
                                visible: false
                                sourceComponent: SentenceTimeline {
                                    onSourceChanging: wordList.rememberPosition()
                                    onClosed: timelineLoader.active = false
                                }
                                onLoaded: item.open()
                            }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.section === settingsDialog.developerSection && !settingsDialog.warningVisible
                        active: settingsDialog.visible && visible
                        sourceComponent: DeveloperSettings {
                            motionEnabled: settingsDialog.motionEnabled
                            testTime: notebook.mascotTestTime
                            onTestTimeRequested: value => notebook.mascotTestTime = value
                            onPreviewRequested: page => notebook.startPreview(page)
                            onNoticeRequested: kind => notebook.noticeRequested(kind)
                            onReplayWarning: {
                                settingsDialog.replayWarning = true
                                settingsPage.contentItem.contentY = 0
                            }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.section === 0
                        active: settingsDialog.visible && visible
                        sourceComponent: DataSyncSettings {
                            canExport: notebook.entry !== null && !notebook.fetchingRarity
                            transferStatus: notebook.fetchingRarity ? qsTr("Fetching word rarity…") : notebook.transferStatus
                            onSyncRequested: {
                                if (backend.githubSyncEnabled || Qt.platform.os === "windows")
                                    backend.syncWithGitHub()
                                else
                                    githubConnectDialog.open()
                            }
                            onReviewRequested: lossDialog.open()
                            onImportRequested: importDialog.open()
                            onExportRequested: downloadDialog.open()
                            onRestoreRequested: restoreDialog.open()
                        }
                    }
                    ModelSettings {
                        id: modelSettings
                        Layout.fillWidth: true
                        visible: settingsDialog.section === 3
                        onSetupRequested: notebook.openSettings(3)
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.section === 4
                        active: settingsDialog.visible && visible
                        sourceComponent: ColumnLayout {

                            SettingsCheckBox {
                                contentItem: OptionLabel {}
                                verticalPadding: 6
                                Layout.fillWidth: true
                                text: qsTr("Auto update in the background")
                                checked: backend.automaticUpdates
                                onToggled: backend.automaticUpdates = checked
                            }

                            RadioPreference {
                                Layout.topMargin: 6
                                title: qsTr("Update download source")
                                options: [
                                    { label: qsTr("GitHub"), value: false },
                                    { label: qsTr("GH-Proxy mirror"), value: true }
                                ]
                                value: backend.preferUpdateMirror
                                onSelected: choice => backend.preferUpdateMirror = choice
                            }

                            SettingsDivider {}

                            Button {
                                id: checkUpdates
                                Layout.maximumWidth: settingsPage.availableWidth
                                Layout.alignment: Qt.AlignLeft
                                flat: true
                                leftPadding: 0
                                rightPadding: 0
                                verticalPadding: 6
                                topInset: 0
                                bottomInset: 0
                                text: qsTr("Check for updates")
                                enabled: !backend.checkingForUpdates && !backend.installingUpdate && !backend.updatePending
                                onClicked: backend.checkForUpdates(true)
                                ClickCursor {}

                                background: null
                                contentItem: RowLayout {
                                    spacing: 7
                                    ControlsImpl.IconImage {
                                        source: "qrc:/icons/update.svg"
                                        sourceSize: Qt.size(18, 18)
                                        color: checkLabel.color
                                    }
                                    Label {
                                        id: checkLabel
                                        Layout.fillWidth: true
                                        text: checkUpdates.text
                                        color: checkUpdates.enabled ? theme.accent : checkUpdates.Material.hintTextColor
                                        font.underline: checkUpdates.hovered || checkUpdates.visualFocus
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }

                            Label {
                                Layout.fillWidth: true
                                text: qsTr("Current version: %1").arg(Qt.application.version)
                                wrapMode: Text.Wrap
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                FontMetrics {
                                    id: statusMetrics
                                    font: updateMessage.font
                                }
                                ControlsImpl.IconImage {
                                    Layout.alignment: Qt.AlignTop
                                    Layout.topMargin: Math.max(0, (statusMetrics.height - implicitHeight) / 2)
                                    visible: backend.showUpdateStatus && backend.upToDate
                                    source: "qrc:/icons/natural.svg"
                                    sourceSize: Qt.size(updateMessage.font.pixelSize, updateMessage.font.pixelSize)
                                    color: "#81C995"
                                    Accessible.ignored: true
                                }
                                Label {
                                    id: updateMessage
                                    Layout.fillWidth: true
                                    // Reserve a second line for wrapped status text in narrow settings windows.
                                    Layout.minimumHeight: Math.ceil(statusMetrics.height) * 2
                                    verticalAlignment: Text.AlignTop
                                    text: backend.showUpdateStatus ? backend.updateStatus : ""
                                    wrapMode: Text.Wrap
                                }
                            }

                            UpdateProgress {
                                visible: backend.installingUpdate
                                Layout.fillWidth: true
                            }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.section === 5
                        active: settingsDialog.visible && visible
                        sourceComponent: ColumnLayout {
                            spacing: 2

                            Repeater {
                                model: backend.sources

                                SettingsCheckBox {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    verticalPadding: 6
                                    contentItem: OptionLabel {}
                                    text: qsTr(modelData.name)
                                    checked: backend.enabledSources.some(source => source.id === modelData.id)
                                    enabled: !checked || backend.enabledSources.length > 1
                                    onToggled: backend.setDictionaryEnabled(modelData.id, checked)
                                }
                            }

                            SettingsDivider {}

                            RadioPreference {
                                title: qsTr("Pronunciation")
                                options: [
                                    { label: qsTr("IPA"), value: 0 },
                                    { label: qsTr("Simplified"), value: 1 },
                                    { label: qsTr("Both"), value: 2 }
                                ]
                                value: backend.pronunciationFormat
                                onSelected: choice => backend.pronunciationFormat = choice
                            }

                            RadioPreference {
                                Layout.topMargin: 6
                                title: qsTr("AI clarification")
                                options: [
                                    { label: qsTr("Precise"), value: "precise" },
                                    { label: qsTr("Accessible"), value: "accessible" },
                                    { label: qsTr("Simple"), value: "simple" }
                                ]
                                value: backend.definitionClarity
                                onSelected: choice => backend.definitionClarity = choice
                            }

                            SettingsNote {
                                text: backend.definitionClarity === "precise"
                                    ? qsTr("Uses more advanced words when they make the meaning clearer.")
                                    : backend.definitionClarity === "simple"
                                    ? qsTr("Uses basic words and short sentences.")
                                    : qsTr("Uses familiar, everyday words and avoids jargon.")
                            }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.section === 1
                        active: settingsDialog.visible && visible
                        sourceComponent: ShortcutSettings {}
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: settingsDialog.section === 2
                        active: settingsDialog.visible && visible
                        sourceComponent: ColumnLayout {

                            Label {
                                text: qsTr("Accent color")
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                Rectangle {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    radius: 4
                                    color: theme.accent
                                    border.color: "#777781"
                                }

                                Dropdown {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    Accessible.name: qsTr("Accent color")
                                    textRole: "label"
                                    valueRole: "color"
                                    model: [
                                        { label: qsTr("System"), color: "" },
                                        { label: qsTr("Rose"), color: "#EBBCBA" },
                                        { label: qsTr("Sand"), color: "#E5C890" },
                                        { label: qsTr("Leaf"), color: "#A7C080" },
                                        { label: qsTr("Teal"), color: "#81C8BE" },
                                        { label: qsTr("Steel blue"), color: "#81A1C1" },
                                        { label: qsTr("Lavender"), color: "#C4A7E7" },
                                        { label: qsTr("Peach"), color: "#EF9F76" }
                                    ]
                                    currentValue: backend.accentOverride
                                    onActivated: backend.accentOverride = currentValue
                                }
                            }

                            Label {
                                Layout.topMargin: 8
                                text: qsTr("Font size")
                            }

                            Slider {
                                id: fontSizeSlider
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                from: 70
                                to: 130
                                stepSize: 10
                                snapMode: Slider.SnapAlways
                                value: backend.fontSizePercent
                                onMoved: backend.fontSizePercent = Math.round(value)
                                Accessible.name: qsTr("Font size")
                                Accessible.description: qsTr("Default size is 100 percent.")
                                ClickCursor {}

                                background: Item {
                                    x: fontSizeSlider.leftPadding
                                    y: (fontSizeSlider.height - height) / 2
                                    width: fontSizeSlider.availableWidth
                                    implicitHeight: 12

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: fontSizeSlider.handle.width / 2
                                        width: Math.max(0, parent.width - fontSizeSlider.handle.width)
                                        height: 2
                                        color: "#7a7a84"
                                    }

                                    Repeater {
                                        id: fontSizeTicks
                                        model: (fontSizeSlider.to - fontSizeSlider.from) / fontSizeSlider.stepSize + 1

                                        Rectangle {
                                            required property int index
                                            readonly property bool defaultTick:
                                                fontSizeSlider.from + index * fontSizeSlider.stepSize === 100
                                            x: fontSizeSlider.handle.width / 2
                                                + index * (parent.width - fontSizeSlider.handle.width) / (fontSizeTicks.count - 1) - width / 2
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 2
                                            height: defaultTick ? 12 : 8
                                            color: defaultTick ? theme.accent : "#90909b"
                                        }
                                    }
                                }
                            }

                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: qsTr("Default")
                                color: backend.fontSizePercent === 100 ? theme.accent : "#9898a2"
                            }

                            Switch {
                                objectName: "animationsSwitch"
                                ClickCursor {}
                                Layout.topMargin: 8
                                text: qsTr("Animations")
                                Accessible.description: qsTr("Animate changes between words.")
                                checked: backend.animationsEnabled
                                onToggled: backend.animationsEnabled = checked
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: 8
                                SidebarHeading { text: qsTr("Sidebar") }
                                Button {
                                    flat: true
                                    text: qsTr("Reset sidebar")
                                    onClicked: notebook.navigationModel.reset()
                                    ClickCursor {}
                                }
                            }
                            Repeater {
                                model: notebook.navigationModel.ordered.filter(item => !item.experimental)
                                SidebarOption {}
                            }
                        }
                    }
                }
            }

            SettingsScrollHint {
                id: settingsPageHint
                objectName: "settingsScrollHint"
                scrollView: settingsPage
                backgroundColor: settingsDialog.background.color
            }

            SettingsScrollHint {
                objectName: "settingsNavigationHint"
                scrollView: settingsNavigation
                backgroundColor: settingsDialog.background.color
            }

        }
    }

    Dialog {
        id: lossDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(440, parent.width - 24)
        title: qsTr("Review removals")
        modal: true
        property string token
        onAboutToShow: {
            token = backend.pendingLoss
            details.text = backend.githubSyncStatus
        }
        contentItem: Label {
            id: details
            wrapMode: Text.Wrap
        }
        footer: DialogButtonBox {
            standardButtons: DialogButtonBox.Cancel
            Button {
                text: qsTr("Allow removals")
                enabled: !!lossDialog.token && lossDialog.token === backend.pendingLoss && !backend.githubSyncBusy
                DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole
                ClickCursor {}
            }
        }
        onAccepted: backend.confirmSyncLoss(token)
    }

    Dialog {
        id: githubConnectDialog
        objectName: "githubSignInDialog"
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(420, parent.width - 24)
        title: qsTr("Connect GitHub")
        modal: true
        onAccepted: backend.syncWithGitHub()

        footer: DialogButtonBox {
            Button {
                ClickCursor {}
                text: qsTr("Sign in with GitHub")
                DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole
            }
            standardButtons: DialogButtonBox.Cancel
        }

        Label {
            width: parent.width
            wrapMode: Text.Wrap
            text: qsTr("Lexicat uses GitHub CLI to sign in and sync your wordbook and recent lookups to a private repository named lexicon-notebook.")
        }
    }

    Dialog {
        id: githubDeviceDialog
        objectName: "githubDeviceDialog"
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(420, parent.width - 24)
        title: qsTr("GitHub sign-in")
        modal: true
        closePolicy: Popup.NoAutoClose
        property bool browserOpened: false
        onClosed: clipboardFeedback.stop()

        Connections {
            target: backend
            function onGithubSyncChanged() {
                if (!backend.githubLoginActive) {
                    githubDeviceDialog.browserOpened = false
                    if (githubDeviceDialog.visible)
                        githubDeviceDialog.close()
                    return
                }

                if (!githubDeviceDialog.visible)
                    githubDeviceDialog.open()
                if (Qt.platform.os === "windows" && backend.githubLoginUrl.length
                        && !githubDeviceDialog.browserOpened) {
                    githubDeviceDialog.browserOpened = true
                    Qt.openUrlExternally(backend.githubLoginUrl)
                }
            }
        }

        ColumnLayout {
            width: parent.width
            spacing: 8

            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: backend.githubLoginCode.length
                    ? (Qt.platform.os === "windows"
                        ? qsTr("Enter this device code in the browser to approve sign-in.")
                        : qsTr("Copy this device activation code, then enter it on GitHub."))
                    : backend.githubLoginUrl.length
                        ? qsTr("Open GitHub to approve sign-in.")
                        : qsTr("Waiting for GitHub to provide sign-in instructions…")
            }

            RowLayout {
                Layout.fillWidth: true
                visible: backend.githubLoginCode.length > 0

                TextField {
                    id: deviceCode
                    objectName: "githubDeviceCode"
                    Layout.fillWidth: true
                    text: backend.githubLoginCode
                    readOnly: true
                    selectByMouse: true
                    font.bold: true
                    Accessible.name: qsTr("GitHub device activation code")
                }

                Button {
                    ClickCursor {}
                    text: clipboardFeedback.running ? qsTr("Copied") : qsTr("Copy code")
                    onClicked: {
                        deviceCode.selectAll()
                        deviceCode.copy()
                        clipboardFeedback.restart()
                    }
                }

                Timer {
                    id: clipboardFeedback
                    interval: 2000
                }
            }
        }

        footer: DialogButtonBox {
            Button {
                ClickCursor {}
                text: qsTr("Open GitHub")
                enabled: backend.githubLoginUrl.length > 0
                onClicked: Qt.openUrlExternally(backend.githubLoginUrl)
            }

            Button {
                ClickCursor {}
                text: qsTr("Cancel")
                onClicked: backend.cancelGitHubSignIn()
            }
        }
    }

    RestoreNotebookDialog {
        id: restoreDialog
        onCompleted: message => notebook.transferStatus = message
    }

    FileDialog {
        id: importDialog
        title: qsTr("Import wordbook")
        nameFilters: [qsTr("Wordbook files (*.json *.json.br)")]
        onAccepted: notebook.transferStatus = backend.importNotebook(selectedFile)
            ? qsTr("Wordbook imported.") : qsTr("Could not import the wordbook.")
    }

    FileDialog {
        id: downloadDialog
        title: qsTr("Export wordbook")
        fileMode: FileDialog.SaveFile
        nameFilters: [qsTr("JSON files (*.json)")]
        defaultSuffix: "json"
        onAccepted: {
            const entries = Array.from(backend.notebook, entry => {
                const share = backend.wordFrequency(entry.word)
                const tier = Frequency.tier(entry.word, share)
                return Object.assign({}, entry, {
                    rarity: Frequency.label(tier),
                    frequency: share > 0 ? share : null,
                    frequencyYear: backend.frequencyYear
                })
            })
            notebook.transferStatus = backend.exportNotebook(selectedFile, entries)
                ? qsTr("Wordbook exported.") : qsTr("Could not download the wordbook.")
        }
    }

    component GroupHeading: Item {
        id: groupHeading
        required property var row
        property int topPadding: 0
        width: parent.width
        height: notebook.groupHeadingHeight + topPadding

        RowLayout {
            id: categoryHeading
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: groupHeading.topPadding
            height: notebook.groupHeadingHeight - 3
            spacing: 4

            ToolButton {
                ClickCursor {}
                readonly property bool folded: !!notebook.foldedGroups[groupHeading.row?.groupKey]
                text: folded ? "+" : "−"
                hoverEnabled: true
                Material.foreground: hovered ? "#ffffff" : "#b8b8c4"
                font.pixelSize: Typography.scaled(Math.round(Typography.sectionLabelSize * 1.2), backend.fontSizePercent, Window.window)
                leftPadding: 0
                rightPadding: 0
                Layout.preferredWidth: notebook.groupNameInset - categoryHeading.spacing
                Layout.preferredHeight: parent.height
                Accessible.name: folded
                    ? qsTr("Expand %1").arg(categoryLabel.text)
                    : qsTr("Collapse %1").arg(categoryLabel.text)
                onClicked: notebook.toggleGroup(groupHeading.row.groupKey)
            }

            Label {
                id: categoryLabel
                Layout.minimumWidth: 0
                Layout.maximumWidth: Math.max(0, categoryHeading.width - notebook.groupNameInset
                    - groupCountLabel.implicitWidth - categoryHeading.spacing - 3)
                text: groupHeading.row?.sourceName ?? (groupHeading.row?.groupKey !== undefined
                    ? Frequency.label(groupHeading.row.groupKey) : "")
                textFormat: Text.PlainText
                HoverHandler { id: headingHover }
                HoverTip {
                    visible: headingHover.hovered && categoryLabel.truncated
                    text: categoryLabel.text
                }
                color: groupHeading.row?.sourceName !== undefined ? theme.accent
                    : groupHeading.row?.groupKey !== undefined ? Frequency.color(groupHeading.row.groupKey) : "#9898a2"
                font.pixelSize: Typography.scaled(Typography.sectionLabelSize, backend.fontSizePercent, Window.window)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Label {
                id: groupCountLabel
                text: groupHeading.row?.groupKey !== undefined ? qsTr("(%1)").arg(groupHeading.row.groupCount) : ""
                color: "#9898a2"
                font.pixelSize: Typography.scaled(Typography.sectionLabelSize, backend.fontSizePercent, Window.window)
                Layout.rightMargin: 3
            }

            Item { Layout.fillWidth: true }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.leftMargin: categoryLabel.x
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: categoryLabel.color
            opacity: 0.65
        }
    }

    GridLayout {
        id: wordPanels
        width: notebook.width
        height: Math.max(0, notebook.viewportHeight - y
            - (wordFormsStatus.visible ? wordFormsStatus.height + notebook.spacing : 0))
        columns: notebook.sideBySide ? 2 : 1
        visible: notebook.savedEntries.length > 0
        columnSpacing: notebook.wordListGap
        rowSpacing: 12

        Item {
            id: browser
            readonly property int statusGap: notebook.compact ? 8 : 14
            readonly property real fullHeight: searchControl.implicitHeight + 8 + order.implicitHeight
                + wordList.anchors.topMargin + recordedStatus.height + statusGap
                + 3 * (notebook.compact ? 38 : 42)
                + (notebook.compact ? Typography.scaled(300, backend.fontSizePercent, Window.window) : 0)
            Layout.fillHeight: notebook.sideBySide
            Layout.fillWidth: !notebook.sideBySide
            Layout.preferredWidth: notebook.wordListWidth
            readonly property real reservedHeight: browserControls.height + wordList.anchors.topMargin + recordedStatus.height
            Layout.preferredHeight: notebook.compactNavigation ? navigator.y + navigator.height
                : notebook.sideBySide ? wordPanels.height : reservedHeight
                + Math.min(Math.max(0, wordPanels.height - reservedHeight) * 0.38,
                    Math.max(wordList.contentHeight, notebook.visibleWordCount * wordList.resultHeight
                        + notebook.groupSectionCount * notebook.groupHeadingHeight
                        + Math.max(0, notebook.groupSectionCount - 1) * notebook.groupSectionGap) + statusGap)
            Layout.alignment: Qt.AlignTop

            GridLayout {
                id: browserControls
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                columns: notebook.compactNavigation && (width >= 320 || wordPanels.height < 260) ? 2 : 1
                columnSpacing: 10
                rowSpacing: 8

                Item {
                    id: searchControl
                    Layout.fillWidth: true
                    Layout.preferredWidth: browserControls.width < 300 ? 185 : 160
                    implicitHeight: 35
                    readonly property int filterWidth: 34

                    WordSearchField {
                        id: notebookSearch
                        objectName: "wordbookSearch"
                        neutralBorder: true
                        filterOpen: searchFilters.visible
                        anchors.fill: parent
                        prompt: qsTr("Search")
                        Accessible.name: qsTr("Search wordbook")
                        rightPadding: searchControl.filterWidth
                            + (clearNotebookSearch.visible ? clearNotebookSearch.width + 6 : 4)

                        ToolButton {
                            ClickCursor {}
                            id: clearNotebookSearch
                            anchors.right: parent.right
                            anchors.rightMargin: searchControl.filterWidth + 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28
                            height: 28
                            visible: notebookSearch.text.length > 0
                            focusPolicy: Qt.TabFocus
                            display: AbstractButton.IconOnly
                            icon.source: "qrc:/icons/clear.svg"
                            icon.width: 14
                            icon.height: 14
                            Accessible.name: qsTr("Clear wordbook search")
                            HoverTip {
                                text: parent.Accessible.name
                                visible: parent.hovered
                            }
                            onClicked: {
                                notebookSearch.clear()
                                notebookSearch.forceActiveFocus()
                            }
                        }
                    }

                    Rectangle {
                        anchors.right: filterSearch.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: 20
                        color: Qt.alpha("#9898a2", 0.28)
                    }

                    ToolButton {
                        id: filterSearch
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: searchControl.filterWidth
                        height: parent.height
                        display: AbstractButton.IconOnly
                        icon.source: "qrc:/icons/filter.svg"
                        icon.width: 18
                        icon.height: 18
                        icon.color: theme.accent
                        Accessible.name: qsTr("Filter wordbook search")
                        ClickCursor {}
                        HoverTip {
                            text: parent.Accessible.name
                            visible: parent.hovered && !searchFilters.visible
                        }
                        onClicked: searchFilters.visible ? searchFilters.close() : searchFilters.open()

                        Popup {
                            id: searchFilters
                            x: parent.width - width
                            y: parent.height + 4
                            margins: 8
                            padding: 8
                            focus: true
                            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                            contentItem: ColumnLayout {
                                spacing: 2
                                SettingsCheckBox {
                                    Layout.fillWidth: true
                                    text: qsTr("Words")
                                    checked: notebook.searchWords
                                    onToggled: notebook.searchWords = checked
                                }
                                SettingsCheckBox {
                                    Layout.fillWidth: true
                                    text: qsTr("Definitions")
                                    checked: notebook.searchDefinitions
                                    onToggled: notebook.searchDefinitions = checked
                                }
                                SettingsCheckBox {
                                    Layout.fillWidth: true
                                    text: qsTr("Saved sentences")
                                    checked: notebook.searchSentences
                                    onToggled: notebook.searchSentences = checked
                                }
                                SettingsCheckBox {
                                    Layout.fillWidth: true
                                    text: qsTr("Tag")
                                    checked: notebook.searchTags
                                    onToggled: notebook.searchTags = checked
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 150
                    Layout.preferredHeight: order.implicitHeight
                    spacing: 8

                    Label {
                        visible: browserControls.columns === 1 || browserControls.width >= 400
                        text: qsTr("Sort by:")
                        color: "#9898a2"
                        font: notebookSearch.font
                        verticalAlignment: Text.AlignVCenter
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Dropdown {
                        id: order
                        objectName: "wordbookSort"
                        currentIndex: backend.wordbookSortOrder
                        onActivated: backend.wordbookSortOrder = currentIndex
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 0
                        implicitHeight: Math.max(28, Math.ceil(sortFont.height) + 4)
                        verticalPadding: 2
                        readonly property int indicatorGap: 6
                        readonly property int leadingPadding: 11
                        readonly property int indicatorInset: (searchControl.filterWidth - indicator.width) / 2
                        leftPadding: mirrored ? indicatorInset + indicator.width + indicatorGap : leadingPadding
                        rightPadding: mirrored ? leadingPadding : indicatorInset + indicator.width + indicatorGap
                        font: notebookSearch.font
                        model: [qsTr("Recently"), qsTr("Date"), qsTr("A-Z"), qsTr("Rarity"), qsTr("Sentence count"), qsTr("Source")]
                        Accessible.name: qsTr("Sort words")
                        HoverTip { visible: order.hovered && !order.popup.visible; text: order.displayText }

                        // Leave room for the longest option without widening the trigger.
                        FontMetrics { id: sortFont; font: order.font }
                        Binding {
                            target: order.popup
                            property: "width"
                            value: Math.min(notebook.width, Math.max(order.width,
                                Math.ceil(Math.max(...order.model.map(label => sortFont.advanceWidth(label)))) + 36))
                        }

                        chevronSize: Qt.size(18, 18)
                        chevronInset: indicatorInset
                        chevronColor: theme.accent

                        background: SearchSurface {
                            focused: order.activeFocus || order.popup.visible
                            neutralBorder: true
                            radius: 5
                        }

                        contentItem: Label {
                            text: order.displayText
                            font: order.font
                            color: Window.window.textPrimary
                            horizontalAlignment: order.mirrored ? Text.AlignRight : Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            WordbookNavigator {
                id: navigator
                visible: notebook.compactNavigation
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: browserControls.bottom
                anchors.topMargin: 6
                width: parent.width
                position: wordList.selectionIndex
                total: notebook.listRows.length
                goldOnly: notebook.goldOnly
                onToggleGold: {
                    const current = notebook.entry?.word
                    notebook.goldOnly = !notebook.goldOnly
                    if (notebook.goldOnly && notebook.listRows.length && !notebook.isGoldWord(current))
                        notebook.selectedWord = notebook.listRows[0].word
                }
                onStep: delta => notebook.stepWord(delta)
            }

            Rectangle {
                anchors.fill: wordList
                visible: wordList.visible
                radius: Window.window.searchRadius
                color: Window.window.surfaceColor
            }

            NavigableList {
                id: wordList
                objectName: "wordbookList"
                visible: !notebook.compactNavigation
                anchors.top: browserControls.bottom
                anchors.topMargin: 15
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.max(0, parent.height - parent.reservedHeight - parent.statusGap)
                readonly property int resultHeight: notebook.searchPattern ? 96 : (notebook.compact ? 38 : 42)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                // Keep the delegates alive when only sentence metadata changed.
                readonly property var incomingRows: notebook.listRows
                onIncomingRowsChanged: {
                    if (sourceAnchor && model && model.length === incomingRows.length
                        && incomingRows.every((row, i) => row.word === model[i].word
                            && row.groupKey === model[i].groupKey && row.groupCount === model[i].groupCount))
                        return
                    if (sourceAnchor)
                        sourceAnchor.rebuilt = true
                    model = incomingRows
                }
                reveal.continuous: notebook.rapidNavigation
                reveal.topInset: notebook.grouped && !currentItem?.modelData.sectionStart ? notebook.groupHeadingHeight : 0

                // The inline heading takes over as its group reaches the top.
                GroupHeading {
                    id: pinnedGroup
                    z: 3
                    width: wordList.width
                    readonly property Item first: notebook.grouped && wordList.count
                        ? wordList.itemAt(1, wordList.contentY + 0.5) : null
                    row: first?.modelData
                    visible: !!row && (!row.sectionStart || first.y + first.headingGap < wordList.contentY)
                    readonly property bool lastInGroup: !!first && !!notebook.listRows[first.index + 1]?.sectionStart
                    y: lastInGroup ? Math.min(0, first.y + first.height - wordList.contentY - height)
                                   : 0

                    Rectangle {
                        z: -1
                        anchors.fill: parent
                        color: Window.window.surfaceColor
                        MouseArea { anchors.fill: parent }
                    }
                }

                readonly property int selectionIndex: notebook.entry
                    ? notebook.listRows.findIndex(row => row.word === notebook.entry.word) : -1

                function syncSelection() {
                    currentIndex = selectionIndex
                }

                // The sorted model is replaced synchronously when an attribution changes.
                // Anchor the headword itself, since its new row may gain or lose a heading.
                property var sourceAnchor: null

                function rememberPosition() {
                    if (!visible || !currentItem || !notebook.entry)
                        return
                    notebook.selectedWord = notebook.entry.word
                    const offset = currentItem.y + currentItem.selectionY - contentY
                    sourceAnchor = { word: notebook.selectedWord, offset: offset, rebuilt: false }
                    reveal.cancel()
                    Qt.callLater(restorePosition)
                }

                function restorePosition() {
                    const anchor = sourceAnchor
                    if (!visible || !anchor || notebook.entry?.word !== anchor.word || !anchor.rebuilt) {
                        sourceAnchor = null
                        return
                    }
                    if (notebook.useGroupFolds) {
                        const row = notebook.words.find(item => item.word === anchor.word)
                        if (row && notebook.foldedGroups[row.groupKey])
                            notebook.toggleGroup(row.groupKey)
                    }
                    syncSelection()
                    if (currentIndex < 0) {
                        sourceAnchor = null
                        return
                    }
                    reveal.cancel()
                    forceLayout()
                    positionViewAtIndex(currentIndex, ListView.Center)
                    forceLayout()
                    if (!currentItem) {
                        sourceAnchor = null
                        return
                    }
                    const inset = notebook.grouped ? notebook.groupHeadingHeight : 0
                    const offset = Math.max(inset, Math.min(anchor.offset, height - currentItem.selectionHeight))
                    const target = currentItem.y + currentItem.selectionY - offset
                    contentY = Math.max(originY, Math.min(target, originY + contentHeight - height))
                    sourceAnchor = null
                }

                onSelectionIndexChanged: syncSelection()
                onModelChanged: {
                    reveal.cancel()
                    Qt.callLater(syncSelection)
                }
                onCurrentItemChanged: if (!sourceAnchor) Qt.callLater(wordList.reveal.showItem)
                onVisibleChanged: if (visible) Qt.callLater(wordList.reveal.showItem)

                highlight: Rectangle {
                    objectName: "wordSelectionLine"
                    readonly property Item row: wordList.currentItem
                    visible: !!row?.selectionVisible && row.modelData.word === notebook.entry?.word
                    x: row?.selectionX ?? 0
                    y: row ? row.y + row.selectionY : 0
                    width: 3
                    height: row?.selectionHeight ?? 0
                    radius: 1
                    z: 2
                    color: theme.accent

                    Behavior on y {
                        enabled: wordList.reveal.motionEnabled && wordList.visible && !wordList.sourceAnchor
                        SmoothedAnimation { duration: 120; velocity: -1; reversingMode: SmoothedAnimation.Immediate }
                    }
                }

                delegate: Column {
                    id: listRow
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    readonly property int headingGap: index > 0 ? notebook.groupSectionGap : 0
                    readonly property bool selectionVisible: wordItem.visible
                    readonly property real selectionX: Math.max(1, (wordItem.leftPadding - 3) / 2)
                    readonly property real selectionY: wordItem.y + wordItem.contentItem.y + listContent.y
                        + (listHeadword.height - selectionHeight) / 2
                    readonly property real selectionHeight: Math.max(22, listHeadword.height + 2)

                    GroupHeading {
                        visible: notebook.grouped && listRow.modelData.sectionStart === true
                        row: listRow.modelData
                        topPadding: listRow.headingGap
                    }

                    ItemDelegate {
                        ClickCursor {}
                        id: wordItem
                        property bool fresh: false
                        function refreshBadge() { fresh = backend.isNewNotebookWord(text) }
                        onTextChanged: refreshBadge()
                        Connections {
                            target: backend
                            function onNewNotebookWordsChanged() { wordItem.refreshBadge() }
                        }
                        Accessible.name: fresh ? qsTr("%1, new").arg(listRow.modelData.word) : listRow.modelData.word
                        verticalPadding: 6
                        leftPadding: notebook.grouped ? notebook.groupNameInset : padding
                        visible: !notebook.grouped || !notebook.foldedGroups[listRow.modelData.groupKey]
                        width: parent.width
                        height: Math.max(listRow.ListView.view.resultHeight, implicitHeight)
                        text: listRow.modelData.word
                        hoverEnabled: true
                        background: Rectangle {
                            radius: 6
                            color: wordItem.down ? Qt.alpha(theme.accent, 0.20)
                                : wordItem.highlighted ? Qt.alpha(theme.accent, 0.13)
                                : wordItem.hovered ? Qt.alpha(theme.accent, 0.06) : "transparent"
                        }
                        readonly property bool isGold: {
                            const row = listRow.modelData.sourceEntry ?? listRow.modelData
                            return notebook.sentenceCounts[row.position] >= notebook.goldThreshold
                        }
                        readonly property color headwordColor: isGold
                            ? (highlighted ? "#f7d77b" : "#c7a14e")
                            : (highlighted ? "#ffffff" : "#b8b8c4")
                        contentItem: Item {
                            implicitHeight: listContent.implicitHeight

                            Column {
                                id: listContent
                                width: parent.width
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3

                                RowLayout {
                                    width: parent.width
                                    spacing: 5
                                    Label {
                                        id: listHeadword
                                        Layout.fillWidth: true
                                        text: listRow.modelData.word
                                        color: wordItem.headwordColor
                                        font.pixelSize: Typography.scaled(notebook.listWordSize, backend.fontSizePercent, Window.window)
                                        font.weight: wordItem.highlighted ? Font.Medium : Font.Normal
                                        textFormat: Text.PlainText
                                        wrapMode: Text.Wrap
                                    }
                                    Label {
                                        visible: wordItem.fresh
                                        text: qsTr("NEW")
                                        color: theme.accent
                                        font.pixelSize: Typography.scaled(11, backend.fontSizePercent, Window.window)
                                        font.weight: Font.Medium
                                        Layout.minimumWidth: implicitWidth
                                    }
                                }

                                Label {
                                    width: parent.width
                                    visible: text.length > 0
                                    text: notebook.searchPreview(listRow.modelData)
                                    textFormat: Text.StyledText
                                    font.pixelSize: Typography.scaled(12, backend.fontSizePercent, Window.window)
                                    color: "#b8b8c4"
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        highlighted: notebook.entry !== null && notebook.entry.word === listRow.modelData.word
                        onClicked: {
                            notebook.finishNavigation()
                            notebook.selectedWord = listRow.modelData.word
                            backend.markNotebookWordOpened(notebook.selectedWord)
                            wordList.forceActiveFocus(Qt.MouseFocusReason)
                        }
                    }
                }
            }

            Rectangle {
                id: recordedStatus
                visible: !notebook.compactNavigation
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                readonly property int horizontalPadding: 12
                readonly property int verticalPadding: 8
                height: recordedContent.implicitHeight + 2 * verticalPadding
                radius: 6
                color: "#17171b"

                ColumnLayout {
                    id: recordedContent
                    anchors.fill: parent
                    anchors.leftMargin: recordedStatus.horizontalPadding
                    anchors.rightMargin: recordedStatus.horizontalPadding
                    anchors.topMargin: recordedStatus.verticalPadding
                    anchors.bottomMargin: recordedStatus.verticalPadding
                    spacing: 5

                    Repeater {
                        model: [
                            { filter: true, icon: "trophy", label: qsTr("Gold"), count: notebook.goldCount, color: "#f7d77b" },
                            { filter: false, icon: "wordbook", label: qsTr("Total"), count: notebook.savedEntries.length, color: "#c9c9d2" }
                        ]

                        AbstractButton {
                            id: recordedRow
                            required property var modelData
                            readonly property bool active: modelData.filter && notebook.goldOnly
                            readonly property color foreground: active ? "#17171b" : modelData.color
                            objectName: modelData.filter ? "goldCountFilter" : ""
                            Layout.fillWidth: true
                            implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
                            leftPadding: 4
                            rightPadding: 4
                            topPadding: 3
                            bottomPadding: 3
                            enabled: modelData.filter
                            hoverEnabled: enabled
                            checkable: modelData.filter
                            checked: active
                            text: modelData.label
                            Accessible.name: modelData.filter
                                ? qsTr("Show only golden words (%L1)").arg(modelData.count) : text
                            onClicked: notebook.goldOnly = checked

                            background: Rectangle {
                                radius: 3
                                color: recordedRow.active ? recordedRow.modelData.color
                                    : recordedRow.hovered ? "#24242a" : "transparent"
                                border.color: recordedRow.visualFocus ? recordedRow.foreground : "transparent"
                            }

                            contentItem: RowLayout {
                                spacing: 10

                                Image {
                                    source: "qrc:/icons/" + modelData.icon + ".svg"
                                    Layout.alignment: Qt.AlignVCenter
                                    Layout.preferredWidth: 16
                                    Layout.preferredHeight: 16
                                    fillMode: Image.PreserveAspectFit
                                    layer.enabled: recordedRow.active
                                    layer.effect: MultiEffect {
                                        colorization: 1
                                        colorizationColor: recordedRow.foreground
                                    }
                                }

                                Label {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    text: modelData.label
                                    color: recordedRow.foreground
                                    font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                                    wrapMode: Text.Wrap
                                }

                                Label {
                                    text: qsTr("%L1").arg(modelData.count)
                                    font.family: lexiconCountDigitFamily
                                    color: recordedRow.foreground
                                    font.pixelSize: Typography.scaled(14, backend.fontSizePercent, Window.window)
                                    Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }
                }
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            visible: notebook.entry !== null
            // Preserve the editor after the first visit.
            active: false
            onVisibleChanged: if (visible) active = true
            Component.onCompleted: if (visible) active = true
            sourceComponent: WordCard {
                wordMapEnabled: notebook.navigationModel.shown("wordmap")
                onSourceChanging: wordList.rememberPosition()
                modelSettings: notebook.modelSettings
                radius: Window.window.searchRadius
                stripRadius: radius
                pronunciationActive: notebook.visible
                sentenceEditors: notebook.sentenceEditors
                previewOnly: notebook.rapidNavigation
                entry: notebook.entry ?? null
                sentenceIndex: notebook.sentenceIndex
                linkRevision: notebook.linkRevision
                highlightDefinition: notebook.searchPattern && notebook.searchDefinitions ? notebook.highlightedText : null
                highlightSentence: notebook.searchPattern && notebook.searchSentences ? notebook.highlightedText : null
                deleteColor: notebook.deleteColor
                onLookupRequested: (word) => notebook.lookupRequested(word)
                onDeleteRequested: (word) => notebook.confirmDelete(word)
                onWordLinkActivated: (word) => notebook.wordLinkActivated(word)
                onFamilyRequested: (family) => notebook.familyRequested(family)
                onStartFamilyRequested: (word) => notebook.startFamilyRequested(word)
            }
        }

        Label {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !notebook.entry
            text: !notebook.searchAnyField && notebook.searchPattern
                ? qsTr("Choose at least one search field in the filter.")
                : notebook.goldOnly ? qsTr("No matching golden words.") : qsTr("No matching Wordbook entries.")
            wrapMode: Text.Wrap
        }
    }

    Flow {
        id: wordFormsStatus
        width: notebook.width
        spacing: 8
        visible: notebook.entry !== null && (backend.scanningWordForms || notebook.wordFormsFailures > 0)

        Label {
            text: backend.scanningWordForms
                ? qsTr("Finding word forms…")
                : qsTr("Could not check %n word(s).", "", notebook.wordFormsFailures)
            width: Math.min(implicitWidth, notebook.width)
            wrapMode: Text.Wrap
        }

        Button {
            ClickCursor {}
            text: qsTr("Retry word forms")
            visible: !backend.scanningWordForms
            onClicked: backend.retryWordForms()
        }
    }

    Dialog {
        id: deleteDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(420, parent.width - 32)
        modal: true
        closePolicy: Popup.CloseOnEscape
        title: qsTr("Delete word")

        property string originalWord: ""
        property bool failed: false

        Binding {
            target: deleteDialog.header
            property: "color"
            value: notebook.deleteColor
        }

        function showFor(word) {
            originalWord = word
            failed = false
            open()
        }

        function submit() {
            if (backend.deleteNotebookWord(originalWord))
                close()
            else
                failed = true
        }

        onOpened: cancelWordAction.forceActiveFocus()

        contentItem: ColumnLayout {
            spacing: 8

            Label {
                Layout.fillWidth: true
                text: qsTr("Delete “%1” and all its saved meanings and sentences?").arg(deleteDialog.originalWord)
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }

            Label {
                Layout.fillWidth: true
                visible: deleteDialog.failed
                text: qsTr("Could not delete the word. Try again.")
                wrapMode: Text.Wrap
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight

                Button {
                    ClickCursor {}
                    id: cancelWordAction
                    text: qsTr("Cancel")
                    flat: true
                    onClicked: deleteDialog.close()
                }

                Button {
                    ClickCursor {}
                    text: qsTr("Delete")
                    Material.foreground: notebook.deleteColor
                    onClicked: deleteDialog.submit()
                }
            }
        }
    }
}
