import QtQuick

QtObject {
    // Persist stable IDs only. Display labels can change independently.
    readonly property var catalog: [
        { page: "dictionary", label: qsTr("Dictionary") },
        { page: "wordbook", label: qsTr("Wordbook") },
        { page: "wordmap", label: qsTr("Wordmap"), experimental: true },
        { page: "notepad", label: qsTr("Notepad"), experimental: true },
        { page: "practice", label: qsTr("Practice") },
        { page: "dashboard", label: qsTr("Dashboard") },
        { page: "calendar", label: qsTr("Activity Calendar") }
    ]
    readonly property var ordered: {
        const saved = Array.from(backend.sidebarPreferences.order ?? [])
        const pages = []
        for (const id of saved) {
            const entry = catalog.find(item => item.page === id)
            if (entry && !pages.includes(entry))
                pages.push(entry)
        }
        return pages.concat(catalog.filter(item => !pages.includes(item)))
    }
    readonly property var visiblePages: {
        // An explicitly empty hidden list means the user enabled every page.
        const hidden = Array.from(backend.sidebarPreferences.hidden
            ?? catalog.filter(item => item.experimental).map(item => item.page))
        const pages = ordered.filter(item => !hidden.includes(item.page))
        return pages.length ? pages : ordered.filter(item => !item.experimental)
    }

    function shown(id) {
        return visiblePages.some(item => item.page === id)
    }

    function save(order, hidden) {
        backend.sidebarPreferences = { order: order, hidden: hidden }
    }

    function setVisible(id, show) {
        if (show === shown(id) || (!show && visiblePages.length <= 1))
            return
        const ids = ordered.map(item => item.page)
        save(ids, ids.filter(page => page === id ? !show : !shown(page)))
    }

    function move(from, to) {
        if (from === to || from < 0 || to < 0 || from >= visiblePages.length || to >= visiblePages.length)
            return
        const ids = ordered.map(item => item.page)
        const hidden = ids.filter(page => !shown(page))
        const source = ids.indexOf(visiblePages[from].page)
        const target = ids.indexOf(visiblePages[to].page)
        ids.splice(target, 0, ids.splice(source, 1)[0])
        save(ids, hidden)
    }

    function reset() {
        backend.sidebarPreferences = {}
    }
}
