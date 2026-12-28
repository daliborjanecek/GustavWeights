//
//  LogFile.swift
//  GustavWeights
//
//  The training log as a CSV file: one row per entry, readable in Numbers
//  or Excel and complete enough to restore the log on another iPhone.
//  The format is described in `GustavWeights-Import-Export.md`.
//
//      exercise,date,value,unit,reps,better,log_reps,one_rep_max_method
//      Squat,2026-12-20T11:10:28Z,100,kg,8,higher,yes,brzycki
//
//  Works with plain values, not with SwiftData objects. `LogImport.swift`
//  decides what of a file is new.
//

import Foundation

/// One entry of the log.
struct LoggedEntry: Equatable {
    var date: Date
    var value: Double
    var reps: Int?
}

/// An exercise with its settings and entries, independent of SwiftData.
struct LoggedExercise: Equatable {
    var name: String
    var unit: ExerciseUnit
    var higherIsBetter = true
    var tracksReps = false
    var method = OneRepMaxMethod.defaultMethod
    var entries: [LoggedEntry] = []

    /// Names are compared without case and surrounding spaces.
    static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// The same name in another unit is another exercise: kilograms
    /// must never mix with pounds.
    func isSameExercise(as other: LoggedExercise) -> Bool {
        unit == other.unit && Self.normalized(name) == Self.normalized(other.name)
    }

    func hasSameSettings(as other: LoggedExercise) -> Bool {
        unit == other.unit
            && higherIsBetter == other.higherIsBetter
            && tracksReps == other.tracksReps
            && method == other.method
    }
}

/// Why a file can't be read at all.
enum LogFileError: Error, Equatable {
    /// Not a text file in UTF-8.
    case notText
    /// The header row lacks these columns.
    case missingColumns([String])
}

enum LogFile {
    /// Columns of an exported file, in this order.
    enum Column: String, CaseIterable {
        case exercise, date, value, unit, reps, better
        case logReps = "log_reps"
        case method = "one_rep_max_method"

        /// The others may be left out of a file put together by hand.
        static let required: [Column] = [.exercise, .date, .value, .unit]
    }

    /// What was read from a file.
    struct Contents: Equatable {
        /// In the order in which they appear in the file.
        var exercises: [LoggedExercise] = []
        /// Numbers of the rows that couldn't be read and were left out.
        /// The header is row 1, as in a spreadsheet.
        var invalidRows: [Int] = []
    }

    // MARK: - Writing

    /// The whole log. An exercise without entries gets one row without
    /// a date and a value, so it is not lost.
    static func csv(_ exercises: [LoggedExercise]) -> String {
        var rows = [Column.allCases.map(\.rawValue)]
        for exercise in exercises {
            let settings = [exercise.higherIsBetter ? "higher" : "lower",
                            exercise.tracksReps ? "yes" : "no",
                            exercise.method.rawValue]
            if exercise.entries.isEmpty {
                rows.append([exercise.name, "", "", exercise.unit.rawValue, ""] + settings)
            }
            for entry in exercise.entries.sorted(by: { $0.date < $1.date }) {
                rows.append([exercise.name,
                             wholeSecond(entry.date).formatted(.iso8601),
                             number(entry.value),
                             exercise.unit.rawValue,
                             entry.reps.map { String($0) } ?? ""] + settings)
            }
        }
        // The byte order mark tells Excel the file is in UTF-8.
        return "\u{FEFF}" + rows
            .map { $0.map(escaped).joined(separator: ",") }
            .joined(separator: "\r\n") + "\r\n"
    }

    /// Name of an exported file without the extension, with the local date.
    ///
    ///     filename(exerciseName: nil)      // "Gustav Weights 2026-12-28"
    ///     filename(exerciseName: "Squat")  // "Gustav Weights Squat 2026-12-28"
    static func filename(exerciseName: String?, date: Date = .now) -> String {
        let day = date.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
        // Characters that would split the path or break the line.
        let forbidden = CharacterSet(charactersIn: "/\\:").union(.controlCharacters).union(.newlines)
        let name = exerciseName?.components(separatedBy: forbidden).joined(separator: "-")
        // File names are limited to 255 bytes.
        return ["Gustav Weights", name.map { String($0.prefix(40)) }, day]
            .compactMap { $0 }
            .joined(separator: " ")
    }

    /// Dates are stored in the file in whole seconds.
    static func wholeSecond(_ date: Date) -> Date {
        Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down))
    }

    /// "100" or "62.5", always with a point and without rounding.
    private static func number(_ value: Double) -> String {
        let text = String(value)
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }

    private static func escaped(_ field: String) -> String {
        let needsQuotes = field.unicodeScalars.contains { "\",;\t\r\n".unicodeScalars.contains($0) }
        return needsQuotes ? "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : field
    }

    // MARK: - Reading

    /// Reads an exported file, also after it was saved by a spreadsheet
    /// that separates columns with semicolons and writes decimal commas.
    static func contents(of data: Data) throws -> Contents {
        guard var text = String(data: data, encoding: .utf8) else { throw LogFileError.notText }
        if text.unicodeScalars.first == "\u{FEFF}" {
            text.unicodeScalars.removeFirst()
        }
        let rows = parsedRows(text, separator: separator(in: text))
        let header = (rows.first ?? []).map { trimmed($0).lowercased() }
        var positions: [Column: Int] = [:]
        for column in Column.allCases {
            positions[column] = header.firstIndex(of: column.rawValue)
        }
        let missing = Column.required.filter { positions[$0] == nil }
        guard missing.isEmpty else { throw LogFileError.missingColumns(missing.map(\.rawValue)) }

        var contents = Contents()
        for (index, row) in rows.enumerated().dropFirst() {
            // Empty rows at the end or between exercises are fine.
            guard row.contains(where: { !trimmed($0).isEmpty }) else { continue }
            let field = { (column: Column) -> String in
                guard let position = positions[column], position < row.count else { return "" }
                return trimmed(row[position])
            }
            guard let parsed = exercise(from: field) else {
                contents.invalidRows.append(index + 1)
                continue
            }
            if let known = contents.exercises.firstIndex(where: { $0.isSameExercise(as: parsed) }) {
                contents.exercises[known].entries += parsed.entries
                // Without the column, reps in any row mean the exercise logs them.
                if field(.logReps).isEmpty, parsed.tracksReps {
                    contents.exercises[known].tracksReps = true
                }
            } else {
                contents.exercises.append(parsed)
            }
        }
        return contents
    }

    /// The exercise of one row with its entry (none when the row has no date
    /// and value), nil when something in the row doesn't make sense.
    private static func exercise(from field: (Column) -> String) -> LoggedExercise? {
        let name = field(.exercise)
        guard !name.isEmpty,
              let unit = ExerciseUnit(rawValue: field(.unit).lowercased()) else { return nil }
        var exercise = LoggedExercise(name: name, unit: unit)

        var reps: Int?
        if !field(.reps).isEmpty {
            guard let count = Int(field(.reps)), count >= 1 else { return nil }
            reps = count
        }

        switch field(.better).lowercased() {
        case "", "higher": exercise.higherIsBetter = true
        case "lower": exercise.higherIsBetter = false
        default: return nil
        }
        switch field(.logReps).lowercased() {
        case "": exercise.tracksReps = reps != nil
        case "yes": exercise.tracksReps = true
        case "no": exercise.tracksReps = false
        default: return nil
        }
        if !field(.method).isEmpty {
            guard let method = OneRepMaxMethod.allCases.first(where: {
                $0.rawValue.lowercased() == field(.method).lowercased()
            }) else { return nil }
            exercise.method = method
        }

        if field(.date).isEmpty && field(.value).isEmpty {
            return reps == nil ? exercise : nil
        }
        guard let date = date(field(.date)), let value = value(field(.value)) else { return nil }
        exercise.entries = [LoggedEntry(date: date, value: value, reps: reps)]
        return exercise
    }

    /// Zero or more, with a decimal point or comma.
    private static func value(_ text: String) -> Double? {
        guard text.allSatisfy({ $0.isASCII && ($0.isNumber || ".,eE+-".contains($0)) }),
              let value = Double(text.replacingOccurrences(of: ",", with: ".")),
              value.isFinite, value >= 0 else { return nil }
        return value
    }

    /// The exported format, or a local date with or without a time.
    private static func date(_ text: String) -> Date? {
        if let date = try? Date(text, strategy: .iso8601) { return date }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.isLenient = false
        for format in ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm", "yyyy-MM-dd"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: text) { return date }
        }
        return nil
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The separator used in the header row, comma when unsure.
    private static func separator(in text: String) -> Unicode.Scalar {
        let header = text.unicodeScalars.prefix { $0 != "\n" && $0 != "\r" }
        let candidates: [Unicode.Scalar] = [",", ";", "\t"]
        let counts = candidates.map { candidate in header.filter { $0 == candidate }.count }
        let best = counts.max() ?? 0
        return candidates[counts.firstIndex(of: best) ?? 0]
    }

    /// Splits CSV into rows of fields. Quoted fields can contain separators,
    /// line breaks and doubled quotes. Goes by scalars, because "\r\n"
    /// is a single `Character` in Swift.
    private static func parsedRows(_ text: String, separator: Unicode.Scalar) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = String.UnicodeScalarView()
        var isQuoted = false
        let scalars = Array(text.unicodeScalars)
        var index = 0

        func endField() {
            row.append(String(field))
            field = String.UnicodeScalarView()
        }
        func endRow() {
            endField()
            rows.append(row)
            row = []
        }

        while index < scalars.count {
            let scalar = scalars[index]
            let next = index + 1 < scalars.count ? scalars[index + 1] : nil
            if isQuoted {
                if scalar == "\"" && next == "\"" {
                    field.append(scalar)
                    index += 1
                } else if scalar == "\"" {
                    isQuoted = false
                } else {
                    field.append(scalar)
                }
            } else if scalar == "\"" && field.isEmpty {
                isQuoted = true
            } else if scalar == separator {
                endField()
            } else if scalar == "\n" || scalar == "\r" {
                if scalar == "\r" && next == "\n" {
                    index += 1
                }
                endRow()
            } else {
                field.append(scalar)
            }
            index += 1
        }
        if !field.isEmpty || !row.isEmpty {
            endRow()
        }
        return rows
    }
}
