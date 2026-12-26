import QtQuick

// Keep matches live for edits, but freeze display order and the fold boundary
// until the next visit so saving a sentence never moves the current definition.
ListModel {
    required property var senses
    required property var savedSenses
    required property string partOfSpeech

    readonly property var matches: {
        const saved = new Map()
        for (const sense of savedSenses) {
            if (sense.partOfSpeech === partOfSpeech)
                saved.set(sense.originalDefinition ?? sense.definition, sense)
        }
        return senses.map(sense => saved.get(sense.definition.trim()))
    }

    property int visibleCount: 1

    Component.onCompleted: prioritizeSaved()
    function prioritizeSaved() {
        const first = []
        const rest = []
        matches.forEach((sense, i) => (sense?.sentences?.length ? first : rest).push(i))
        visibleCount = Math.max(1, first.length)
        const indices = first.concat(rest)
        if (count !== indices.length) {
            clear()
            for (const sourceIndex of indices)
                append({ sourceIndex: sourceIndex })
            return
        }
        for (let to = 0; to < count; ++to) {
            let from = to
            while (get(from).sourceIndex !== indices[to])
                ++from
            if (from !== to)
                move(from, to, 1)
        }
    }
}
