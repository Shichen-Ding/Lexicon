import QtQuick

QtObject {
    readonly property int sentenceGoal: 5
    readonly property int matchWords: 15
    readonly property int matchGoal: sentenceGoal + matchWords
    readonly property int recorded: backend.notebook.length
    readonly property bool sentenceUnlocked: recorded >= sentenceGoal
    readonly property bool matchUnlocked: recorded >= matchGoal
    readonly property bool newSentence: sentenceUnlocked && !backend.openedPracticeExercises.includes("sentence")
    readonly property bool newMatch: matchUnlocked && !backend.openedPracticeExercises.includes("match")
    readonly property int pendingGoal: newMatch ? matchGoal : newSentence ? sentenceGoal : 0
    readonly property bool notify: pendingGoal > backend.seenPracticeGoal
}
