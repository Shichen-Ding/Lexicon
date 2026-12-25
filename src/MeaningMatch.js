.pragma library
.import "Frequency.js" as Frequency

const choiceCount = 3

function normalize(text) {
    return text.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim()
}

function keywords(text) {
    return Array.from(new Set(text.split(" ").filter(token =>
        token && !/^(a|an|the|of|to|in|for|or|and|that|is|with|on|by)$/.test(token))))
}

function buildPool(entries, frequency) {
    const groups = new Map()
    for (const entry of entries) {
        const key = normalize(entry.word)
        if (!key) continue
        let tier
        for (const sense of entry.senses || []) {
            const pos = (sense.partOfSpeech || "").trim().toLowerCase()
            const gloss = normalize(sense.definition || "")
            if (!pos || !gloss) continue
            if (!groups.has(pos)) groups.set(pos, new Map())
            const group = groups.get(pos)
            if (!group.has(key))
                group.set(key, { key, word: entry.word, senses: entry.senses, meanings: [], choices: [] })
            const word = group.get(key)
            // Even a meaning without examples can make a distractor ambiguous.
            const meaning = { gloss, terms: keywords(gloss) }
            word.meanings.push(meaning)
            const sentences = (sense.sentences || []).filter(s => s.trim())
            if (!sentences.length || (" " + gloss + " ").includes(" " + key + " ")) continue
            if (tier === undefined) tier = Frequency.tier(entry.word, frequency(entry.word))
            word.tier = tier
            word.choices.push({ definition: sense.definition, sentences, meaning })
        }
    }
    const pool = []
    for (const [pos, group] of groups) {
        const words = Array.from(group.values()).filter(w => w.choices.length)
        if (words.length < choiceCount) continue
        for (const word of words) {
            word.choices.sort((a, b) => b.sentences.length - a.sentences.length)
            for (const sense of word.choices)
                pool.push({ pos, words, word, sense })
        }
    }
    return pool
}

function conflicts(target, other) {
    const prompt = target.sense.meaning
    if ((" " + prompt.gloss + " ").includes(" " + other.key + " ")) return true
    return other.meanings.some(m => {
        if (m.gloss === prompt.gloss ||
            (" " + m.gloss + " ").includes(" " + target.word.key + " ")) return true
        const shared = m.terms.filter(t => prompt.terms.includes(t)).length
        return shared > 0 && (shared === Math.min(m.terms.length, prompt.terms.length)
            || shared * 3 >= 2 * Math.max(m.terms.length, prompt.terms.length))
    })
}

function shuffle(items) {
    for (let i = items.length - 1; i > 0; --i) {
        const j = Math.floor(Math.random() * (i + 1))
        const tmp = items[i]
        items[i] = items[j]
        items[j] = tmp
    }
    return items
}

function makeCard(word, sense, pos) {
    // Keep the tested part of speech first and preserve saved order within each group.
    const groups = new Map([[pos, []]])
    for (const saved of word.senses) {
        const label = (saved.partOfSpeech || "").trim().toLowerCase()
        if (!groups.has(label)) groups.set(label, [])
        groups.get(label).push(saved.definition)
    }
    return { word: word.word, sentences: sense.sentences,
             groups: Array.from(groups, ([label, definitions]) => ({ label, definitions })) }
}

function draw(pool, previous) {
    const targets = shuffle(pool.slice())
    const last = targets.indexOf(previous)
    if (last >= 0) targets.push(targets.splice(last, 1)[0])
    for (const target of targets) {
        const answer = target.word
        const cards = [makeCard(answer, target.sense, target.pos)]
        // Sample within equal ranks. Phrase and unknown tiers aren't numeric rarities.
        const ranks = []
        for (const other of target.words) {
            if (other === answer || conflicts(target, other)) continue
            const distance = answer.tier === other.tier ? 0
                : Math.max(answer.tier, other.tier) >= 5 ? 5 : Math.abs(answer.tier - other.tier)
            const rank = distance + (other.choices[0].sentences.length < 2 ? 1 : 0)
            if (!ranks[rank]) ranks[rank] = []
            ranks[rank].push(other)
        }
        for (const bucket of ranks) {
            if (!bucket) continue
            for (const other of shuffle(bucket)) {
                cards.push(makeCard(other, other.choices[0], target.pos))
                if (cards.length === choiceCount) break
            }
            if (cards.length === choiceCount) break
        }
        if (cards.length === choiceCount) {
            shuffle(cards)
            return { target, cards, correct: cards.findIndex(c => c.word === answer.word) }
        }
    }
    return null
}
