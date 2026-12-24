import QtQuick

// Only reorder display indices. Moving rows keeps editors and pending AI
// requests attached to their original sense when a sentence is saved.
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

    readonly property var recorded: matches.map(sense => (sense?.sentences?.length ?? 0) > 0)
    readonly property int visibleCount: Math.max(1, recorded.filter(Boolean).length)

    onRecordedChanged: {
        const first = []
        const rest = []
        recorded.forEach((hasSentences, i) => (hasSentences ? first : rest).push(i))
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
