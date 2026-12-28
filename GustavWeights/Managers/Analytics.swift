//
//  Analytics.swift
//  GustavWeights
//
//  The only place the app sends signals to TelemetryDeck from,
//  same setup as in GustavTimer.
//
//  Signal names live in `AnalyticsSignal`, parameters are put together
//  by the pure functions below. The list of signals and their parameters
//  is in `GustavWeights-Analytika.md`.
//
//  Privacy: only the shape of the training log and choices in the app are
//  sent. Exercise names (typed by the user) and logged values are never sent.
//
//      Analytics.weightAdded(to: exercise, value: 100, reps: 8)
//

import Foundation
import TelemetryDeck

/// Signal names. Don't rename existing ones, the dashboard history depends on them.
enum AnalyticsSignal: String {
    // Logging
    case weightAdded = "weight.added"
    case weightEdited = "weight.edited"
    case weightDeleted = "weight.deleted"
    case weightMoved = "weight.moved"

    // Exercises
    case exerciseAdded = "exercise.added"
    case exerciseDeleted = "exercise.deleted"
    case exercisesReordered = "exercise.reordered"
    case exerciseScrubbed = "exercise.scrubbed"

    // Detail
    case detailOpened = "detail.opened"
    case chartDaySelected = "chart.day_selected"

    // Settings
    case settingChanged = "settings.changed"

    // Import and export
    case logExported = "log.exported"
    case logImported = "log.imported"
}

/// What a newly logged value did to the personal record – `pr` parameter of `weight.added`.
enum PersonalRecordOutcome: String {
    /// The first entry of the exercise.
    case first
    /// Beats the existing PR.
    case new
    /// Same as the existing PR.
    case tied
    /// Worse than the PR.
    case none
}

/// Repetitions of a new entry – `reps` parameter of `weight.added`.
enum RepsOutcome: String {
    /// The exercise doesn't log repetitions (setting off, or not a weight unit).
    case off
    /// Repetitions were filled in.
    case logged
    /// The exercise logs repetitions, but the field was left empty.
    case skipped

    init(usesReps: Bool, reps: Int?) {
        if !usesReps {
            self = .off
        } else {
            self = reps == nil ? .skipped : .logged
        }
    }
}

/// Where a new entry was added from – `from` of `weight.added`.
enum AddSource: String {
    /// ADD WEIGHT / REPS / TIME button or pull to add on the main screen.
    case main
    /// Plus button in the detail.
    case detail
}

/// Where an entry was moved to another exercise from – `from` of `weight.moved`.
enum MoveSource: String {
    /// Swipe action in the history in the detail.
    case history
    /// Move to exercise button in Edit entry.
    case edit
}

/// How the user switched exercises with a finger held down – `method` of `exercise.scrubbed`.
enum ScrubMethod: String {
    /// Tap or slide on the page indicator.
    case indicator
    /// Long press on the cards, then slide.
    case hold
}

/// What was exported – `scope` of `log.exported`.
enum ExportScope: String {
    /// The whole log.
    case all
    /// Only the exercise whose detail was open.
    case one
}

enum Analytics {

    // MARK: - Setup

    /// Gustav Weights app ID in TelemetryDeck.
    static let appID = "798D51BF-C9C4-44B4-8071-391812B64463"

    /// Number of exercises on the main screen, sent with every signal.
    /// Kept up to date by `ContentView`.
    static var exerciseCount = 0

    private static var isInitialized = false

    /// Call once at launch, before any signal.
    static func initialize() {
        let config = TelemetryDeck.Config(appID: appID)
        // State of the app with every signal, so signals can be filtered
        // by it without repeating it in every call.
        config.defaultParameters = {
            ["exercise_count": String(Analytics.exerciseCount)]
        }
        TelemetryDeck.initialize(config: config)
        isInitialized = true
    }

    // MARK: - Sending

    static func send(_ signal: AnalyticsSignal, parameters: [String: String] = [:], floatValue: Double? = nil) {
        guard isInitialized else { return }
        TelemetryDeck.signal(signal.rawValue, parameters: parameters, floatValue: floatValue)
    }

    // MARK: - Logging

    /// `weight.added`. Call before the new value is appended, so the PR
    /// and the previous entry are still the old ones.
    static func weightAdded(to exercise: Exercise, value: Double, reps: Int?,
                            source: AddSource = .main, now: Date = .now) {
        let parameters = weightAddedParameters(
            unit: exercise.unit,
            higherIsBetter: exercise.higherIsBetter,
            existingValues: exercise.weights.map(\.value),
            lastEntryDate: exercise.weights.map(\.date).max(),
            value: value,
            reps: RepsOutcome(usesReps: exercise.usesReps, reps: reps),
            source: source,
            now: now
        )
        send(.weightAdded, parameters: parameters)
        guard isInitialized else { return }
        TelemetryDeck.coreFeatureUsed(featureName: "weight_added")
    }

    /// Parameters of `weight.added`.
    ///
    ///     weightAddedParameters(unit: .kilograms, higherIsBetter: true,
    ///                           existingValues: [80, 90], lastEntryDate: twoDaysAgo,
    ///                           value: 95, reps: .logged, source: .detail)
    ///     // ["unit": "kg", "higher_is_better": "true", "pr": "new",
    ///     //  "entry_count": "3", "days_since_last": "1-3", "reps": "logged",
    ///     //  "from": "detail"]
    static func weightAddedParameters(
        unit: ExerciseUnit,
        higherIsBetter: Bool,
        existingValues: [Double],
        lastEntryDate: Date?,
        value: Double,
        reps: RepsOutcome = .off,
        source: AddSource = .main,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [String: String] {
        [
            "unit": unit.rawValue,
            "higher_is_better": boolValue(higherIsBetter),
            "pr": personalRecordOutcome(of: value, existing: existingValues, higherIsBetter: higherIsBetter).rawValue,
            "entry_count": countBucket(existingValues.count + 1),
            "days_since_last": daysSinceBucket(from: lastEntryDate, to: now, calendar: calendar),
            "reps": reps.rawValue,
            "from": source.rawValue
        ]
    }

    static func personalRecordOutcome(of value: Double, existing: [Double], higherIsBetter: Bool) -> PersonalRecordOutcome {
        guard let record = higherIsBetter ? existing.max() : existing.min() else { return .first }
        if value == record { return .tied }
        let isBetter = higherIsBetter ? value > record : value < record
        return isBetter ? .new : .none
    }

    /// `weight.edited` – an entry was changed in the detail.
    /// Sends nothing when neither the value, the reps nor the date changed.
    static func weightEdited(unit: ExerciseUnit, valueChanged: Bool, repsChanged: Bool, dateChanged: Bool) {
        guard let changed = editedFields(valueChanged: valueChanged,
                                         repsChanged: repsChanged,
                                         dateChanged: dateChanged) else { return }
        send(.weightEdited, parameters: ["unit": unit.rawValue, "changed": changed])
    }

    /// The changed fields joined with `+` in a fixed order, nil when nothing changed.
    ///
    ///     editedFields(valueChanged: true, repsChanged: false, dateChanged: true)  // "value+date"
    ///     editedFields(valueChanged: false, repsChanged: true, dateChanged: false) // "reps"
    static func editedFields(valueChanged: Bool, repsChanged: Bool, dateChanged: Bool) -> String? {
        let fields = [
            valueChanged ? "value" : nil,
            repsChanged ? "reps" : nil,
            dateChanged ? "date" : nil
        ].compactMap { $0 }
        return fields.isEmpty ? nil : fields.joined(separator: "+")
    }

    /// `weight.deleted` – entries removed from the history in the detail.
    /// Call after deleting, `entry_count` is what is left.
    static func weightsDeleted(count: Int, from exercise: Exercise) {
        send(.weightDeleted, parameters: [
            "unit": exercise.unit.rawValue,
            "deleted_count": String(count),
            "entry_count": countBucket(exercise.weights.count)
        ])
    }

    /// `weight.moved` – an entry was moved to another exercise.
    static func weightMoved(from exercise: Exercise, to target: Exercise, source: MoveSource) {
        send(.weightMoved, parameters: [
            "unit": exercise.unit.rawValue,
            "same_unit": boolValue(exercise.unit == target.unit),
            "from": source.rawValue
        ])
    }

    // MARK: - Exercises

    /// `exercise.added`. `exerciseCount` includes the new exercise.
    static func exerciseAdded(_ exercise: Exercise, exerciseCount: Int, maxExercises: Int) {
        send(.exerciseAdded, parameters: [
            "unit": exercise.unit.rawValue,
            "higher_is_better": boolValue(exercise.higherIsBetter),
            "tracks_reps": boolValue(exercise.usesReps),
            "at_limit": boolValue(exerciseCount >= maxExercises)
        ])
    }

    /// `exercise.deleted`. Call before deleting, while the entries still exist.
    static func exerciseDeleted(_ exercise: Exercise) {
        send(.exerciseDeleted, parameters: [
            "unit": exercise.unit.rawValue,
            "higher_is_better": boolValue(exercise.higherIsBetter),
            "entry_count": countBucket(exercise.weights.count),
            "training_days": countBucket(TrainingDay.days(from: exercise.weights).count)
        ])
    }

    /// `exercise.reordered` – one drag in Reorder exercises.
    static func exercisesReordered() {
        send(.exercisesReordered)
    }

    /// `exercise.scrubbed` – the finger was lifted after switching exercises
    /// on the page indicator or by holding the cards.
    static func exerciseScrubbed(method: ScrubMethod) {
        send(.exerciseScrubbed, parameters: ["method": method.rawValue])
    }

    // MARK: - Detail

    /// `detail.opened` – the detail sheet with the chart and history.
    static func detailOpened(_ exercise: Exercise) {
        send(.detailOpened, parameters: [
            "unit": exercise.unit.rawValue,
            "entry_count": countBucket(exercise.weights.count),
            "training_days": countBucket(TrainingDay.days(from: exercise.weights).count)
        ])
    }

    /// `chart.day_selected` – a bar in the chart was tapped (not deselected).
    static func chartDaySelected(trainingDays: Int, isScrollable: Bool) {
        send(.chartDaySelected, parameters: [
            "training_days": countBucket(trainingDays),
            "scrollable": boolValue(isScrollable)
        ])
    }

    // MARK: - Settings

    /// `settings.changed` – one option of an exercise changed.
    ///
    ///     Analytics.settingChanged("unit", value: ExerciseUnit.reps, hasEntries: true)
    ///     Analytics.settingChanged("name", value: "renamed", hasEntries: false)
    static func settingChanged(_ setting: String, value: Any, hasEntries: Bool) {
        send(.settingChanged, parameters: [
            "setting": setting,
            "value": settingValue(value),
            "has_entries": boolValue(hasEntries)
        ])
    }

    static func settingValue(_ value: Any) -> String {
        switch value {
        case let bool as Bool:
            return boolValue(bool)
        case let raw as any RawRepresentable:
            return "\(raw.rawValue)"
        default:
            return "\(value)"
        }
    }

    // MARK: - Import and export

    /// `log.exported` – the log or one exercise was saved to a file.
    static func logExported(_ scope: ExportScope, format: ExportFormat, entryCount: Int) {
        send(.logExported, parameters: [
            "scope": scope.rawValue,
            "format": format.rawValue,
            "entry_count": countBucket(entryCount)
        ])
    }

    /// `log.imported` – the user confirmed the import of a file.
    static func logImported(_ plan: LogImport, invalidRowCount: Int) {
        send(.logImported, parameters: [
            "new_entries": countBucket(plan.newEntryCount),
            "new_exercises": countBucket(plan.newExerciseCount),
            "duplicates": countBucket(plan.duplicateCount),
            "invalid_rows": countBucket(invalidRowCount),
            "over_limit": boolValue(!plan.exercisesOverLimit.isEmpty)
        ])
    }

    // MARK: - Helpers

    static func boolValue(_ value: Bool) -> String {
        value ? "true" : "false"
    }

    /// Counts rounded to groups, so they can be compared in a chart.
    ///
    ///     countBucket(1)   // "1"
    ///     countBucket(7)   // "6-10"
    ///     countBucket(120) // "100+"
    static func countBucket(_ count: Int) -> String {
        switch count {
        case ..<1:     return "0"
        case 1:        return "1"
        case 2...5:    return "2-5"
        case 6...10:   return "6-10"
        case 11...25:  return "11-25"
        case 26...50:  return "26-50"
        case 51...100: return "51-100"
        default:       return "100+"
        }
    }

    /// Calendar days since the previous entry, in groups. `first` when there is none.
    ///
    ///     daysSinceBucket(from: yesterday, to: .now)  // "1-3"
    static func daysSinceBucket(from date: Date?, to now: Date, calendar: Calendar = .current) -> String {
        guard let date else { return "first" }
        let days = calendar.dateComponents([.day],
                                           from: calendar.startOfDay(for: date),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ..<1:    return "0"
        case 1...3:   return "1-3"
        case 4...7:   return "4-7"
        case 8...14:  return "8-14"
        case 15...30: return "15-30"
        case 31...90: return "31-90"
        default:      return "90+"
        }
    }
}
