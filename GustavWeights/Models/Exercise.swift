//
//  Exercise.swift
//  GustavWeights
//
//  Created by Dalibor Janeček on 10.03.2024.
//

import Foundation
import SwiftData

@Model
class Exercise {
    var name: String
    /// Position on the main screen, set by the user in Reorder exercises.
    /// Exercises with the same order (e.g. all existing ones = 0) are sorted by name.
    var order: Int = 0
    /// Raw value of `ExerciseUnit`. Existing exercises are in kilograms.
    var unitRawValue: String = ExerciseUnit.kilograms.rawValue
    /// True when a smaller number is a better result, e.g. the time of a run.
    /// Stored inverted (see `higherIsBetter`): when SwiftData migrates exercises
    /// created before this property existed, it fills the new column with
    /// false and ignores the default value written here. With a stored
    /// `higherIsBetter = true` those exercises became "lower is better",
    /// so their PR turned into the lowest weight ever logged.
    var lowerIsBetter: Bool = false
    /// True when each entry also logs the number of repetitions.
    /// Off by default; existing exercises migrate with false too.
    /// Only used for weight units, see `usesReps`.
    var tracksReps: Bool = false
    /// Raw value of `OneRepMaxMethod`, nil = the default (Brzycki).
    /// Optional, so exercises created before it existed migrate to nil
    /// and keep the formula they always had.
    var oneRepMaxMethodRawValue: String? = nil
    /// Deleting an exercise deletes all of its records too,
    /// so no orphaned `Weight` objects stay in the store.
    @Relationship(deleteRule: .cascade) var weights: [Weight]

    init(name: String, order: Int = 0, unit: ExerciseUnit = .kilograms, higherIsBetter: Bool = true, tracksReps: Bool = false) {
        self.name = name
        self.order = order
        self.unitRawValue = unit.rawValue
        self.lowerIsBetter = !higherIsBetter
        self.tracksReps = tracksReps
        self.weights = []
    }
}

extension Exercise {
    /// Order of exercises everywhere in the app.
    static var sortOrder: [SortDescriptor<Exercise>] {
        [SortDescriptor(\.order), SortDescriptor(\.name)]
    }

    var unit: ExerciseUnit {
        get { ExerciseUnit(rawValue: unitRawValue) ?? .kilograms }
        set { unitRawValue = newValue.rawValue }
    }

    /// How this exercise estimates the one-rep max.
    var oneRepMaxMethod: OneRepMaxMethod {
        get { oneRepMaxMethodRawValue.flatMap(OneRepMaxMethod.init(rawValue:)) ?? .defaultMethod }
        set { oneRepMaxMethodRawValue = newValue.rawValue }
    }

    /// True when a bigger number is a better result (weight, reps),
    /// false e.g. for the time of a run.
    var higherIsBetter: Bool {
        get { !lowerIsBetter }
        set { lowerIsBetter = !newValue }
    }

    /// The best value ever logged (the highest, or the lowest when lower
    /// is better), 0 when there is no record yet.
    var personalRecord: Double {
        let values = weights.map(\.value)
        return (higherIsBetter ? values.max() : values.min()) ?? 0
    }

    /// True when entries log repetitions next to the weight.
    /// Repetitions of a reps or time exercise make no sense, so the setting
    /// is ignored there (and kept, in case the unit is switched back).
    var usesReps: Bool {
        tracksReps && unit.isWeight
    }

    /// True when the one-rep max estimate applies: the slider in the detail
    /// and the estimated line in the chart. The formula assumes a heavier
    /// weight is better, so not e.g. for assisted pull-ups.
    var showsOneRepMax: Bool {
        usesReps && higherIsBetter
    }

    /// The entry with the highest estimated one-rep max (weight and reps),
    /// nil when there is no entry yet.
    var bestOneRepMaxEntry: Weight? {
        let method = oneRepMaxMethod
        return weights.max { method.estimate($0) < method.estimate($1) }
    }

    /// The best estimated one-rep max of all entries, 0 without entries.
    /// Never lower than the PR: a single rep counts as the weight itself.
    var estimatedOneRepMax: Double {
        bestOneRepMaxEntry.map { oneRepMaxMethod.estimate($0) } ?? 0
    }

    /// Repetitions of the most recent entry that has them,
    /// used to prefill the next entry.
    var lastReps: Int? {
        weights
            .filter { $0.reps != nil }
            .max { $0.date < $1.date }?
            .reps
    }

    /// "100 kg", or "100 kg × 8" when the entry has repetitions.
    func format(_ entry: Weight) -> String {
        let value = unit.format(entry.value)
        guard usesReps, let reps = entry.reps else { return value }
        return "\(value) × \(reps)"
    }

    /// True when `value` is a better result than `other` for this exercise.
    func isBetter(_ value: Double, than other: Double) -> Bool {
        higherIsBetter ? value > other : value < other
    }
}
