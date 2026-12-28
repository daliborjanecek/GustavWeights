//
//  LogImport.swift
//  GustavWeights
//
//  Works out what importing a file would add to the log, before anything
//  is changed. An import only adds: nothing in the app is deleted or
//  overwritten, and importing the same file twice adds nothing new.
//

import Foundation

struct LogImport: Equatable {
    enum Target: Equatable {
        /// Index of an exercise in the app.
        case existing(Int)
        case new
    }

    /// One exercise of the file and where it goes.
    struct Item: Equatable {
        var target: Target
        /// Settings from the file and only the entries that will be added.
        var exercise: LoggedExercise
        /// True for a new exercise and for one without entries (e.g. those
        /// the app starts with): it takes over the settings from the file.
        /// An exercise with entries keeps the settings it has.
        var takesSettings: Bool
    }

    var items: [Item] = []
    /// Entries that already are in the app.
    var duplicateCount = 0
    /// Names of the exercises left out, because the app would have too many.
    var exercisesOverLimit: [String] = []
    /// True when the log had no entries: a restore on a new iPhone, so the
    /// exercises are put in the order of the file.
    var takesOrder = false

    var newEntryCount: Int { items.reduce(0) { $0 + $1.exercise.entries.count } }
    var newExerciseCount: Int { items.filter { $0.target == .new }.count }
    /// Exercises already in the app that get new entries or settings.
    var changedExerciseCount: Int {
        items.filter { $0.target != .new && ($0.takesSettings || !$0.exercise.entries.isEmpty) }.count
    }
    var isEmpty: Bool { newExerciseCount == 0 && changedExerciseCount == 0 }

    init(file: [LoggedExercise], existing: [LoggedExercise], maxExercises: Int) {
        takesOrder = existing.allSatisfy(\.entries.isEmpty)
        var freePlaces = max(maxExercises - existing.count, 0)
        /// Exercises in the app already paired with one from the file.
        var paired: Set<Int> = []

        for exercise in file {
            let same = existing.indices.filter { existing[$0].isSameExercise(as: exercise) }
            let target = same.first { !existing[$0].entries.isEmpty && !paired.contains($0) }
                ?? same.first { !paired.contains($0) }
                // An empty exercise of the same name can still change its unit.
                ?? existing.indices.first {
                    !paired.contains($0) && existing[$0].entries.isEmpty
                        && LoggedExercise.normalized(existing[$0].name) == LoggedExercise.normalized(exercise.name)
                        // Unless the file has an exercise for it in its own unit.
                        && !file.contains(where: existing[$0].isSameExercise)
                }

            guard let target else {
                guard freePlaces > 0 else {
                    exercisesOverLimit.append(exercise.name)
                    continue
                }
                freePlaces -= 1
                items.append(Item(target: .new, exercise: exercise, takesSettings: true))
                continue
            }

            paired.insert(target)
            var added = exercise
            // Two exercises in the app can have the same name, an entry of either is not new.
            added.entries = Self.newEntries(exercise.entries, existing: same.flatMap { existing[$0].entries })
            duplicateCount += exercise.entries.count - added.entries.count
            items.append(Item(target: .existing(target),
                              exercise: added,
                              takesSettings: existing[target].entries.isEmpty
                                  && !existing[target].hasSameSettings(as: exercise)))
        }
    }

    private struct EntryKey: Hashable {
        let date: Date
        let value: Double
        let reps: Int?

        init(_ entry: LoggedEntry) {
            date = LogFile.wholeSecond(entry.date)
            value = entry.value
            reps = entry.reps
        }
    }

    /// Entries of the file that aren't in the app: another date (to the
    /// second), value or reps. Counted, so two identical entries stay two.
    private static func newEntries(_ entries: [LoggedEntry], existing: [LoggedEntry]) -> [LoggedEntry] {
        var known = Dictionary(existing.map { (EntryKey($0), 1) }, uniquingKeysWith: +)
        return entries.filter { entry in
            let key = EntryKey(entry)
            guard let count = known[key], count > 0 else { return true }
            known[key] = count - 1
            return false
        }
    }
}
