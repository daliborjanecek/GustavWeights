//
//  LogReport.swift
//  GustavWeights
//
//  The training log for reading, as plain text or as HTML that
//  `LogPDF.swift` turns into a PDF. One line per training day, newest first,
//  with the PR and the estimated one-rep max of each exercise on top.
//  It can't be imported back, that is what the CSV in `LogFile.swift` is for.
//
//      SQUAT
//      PR: 110 kg (12 Dec 2026)
//      Est. 1RM: 124.14 kg (Brzycki)
//
//      20 Dec 2026  100 kg × 8, 105 kg × 5
//      12 Dec 2026  110 kg × 1 (PR)
//

import Foundation

struct LogReport {
    /// What is written about one exercise, shared by both formats.
    struct Section: Equatable {
        struct Entry: Equatable {
            let text: String
            let isRecord: Bool
        }

        struct Day: Equatable {
            let date: String
            /// In the order they were logged.
            let entries: [Entry]
        }

        let title: String
        /// PR and the estimated one-rep max.
        let summary: [String]
        /// Newest first.
        let days: [Day]
    }

    static let title = "Gustav Weights"
    private static let noEntries = "No entries yet"

    let sections: [Section]
    private let exported: String

    init(_ exercises: [LoggedExercise], date: Date = .now, calendar: Calendar = .current) {
        sections = exercises.map { Self.section($0, calendar: calendar) }
        exported = "Exported \(Self.format(date))"
    }

    // MARK: - Content

    private static func section(_ exercise: LoggedExercise, calendar: Calendar) -> Section {
        let values = exercise.entries.map(\.value)
        guard let record = exercise.higherIsBetter ? values.max() : values.min() else {
            return Section(title: exercise.name, summary: [noEntries], days: [])
        }

        // Same rules as in the detail, see `Exercise.usesReps` and `showsOneRepMax`.
        let usesReps = exercise.tracksReps && exercise.unit.isWeight
        let sorted = exercise.entries.sorted { $0.date < $1.date }

        var summary: [String] = []
        // The day the PR was reached for the first time.
        if let first = sorted.first(where: { $0.value == record }) {
            summary.append("PR: \(exercise.unit.format(record)) (\(format(first.date)))")
        }
        if usesReps && exercise.higherIsBetter {
            let best = sorted.map { exercise.method.estimate(weight: $0.value, reps: $0.reps) }.max() ?? record
            summary.append("Est. 1RM: \(exercise.unit.format(best)) (\(exercise.method.name))")
        }

        let byDay = Dictionary(grouping: sorted) { calendar.startOfDay(for: $0.date) }
        let days = byDay.keys.sorted(by: >).map { day in
            let entries = byDay[day, default: []].map { entry in
                let value = exercise.unit.format(entry.value)
                let reps = usesReps ? entry.reps.map { " × \($0)" } : nil
                return Section.Entry(text: value + (reps ?? ""), isRecord: entry.value == record)
            }
            return Section.Day(date: format(day), entries: entries)
        }
        return Section(title: exercise.name, summary: summary, days: days)
    }

    /// Same dates as in the history in the detail.
    private static func format(_ date: Date) -> String {
        date.formatted(.dateTime.day().month().year())
    }

    // MARK: - Plain text

    var text: String {
        var blocks = ["\(Self.title.uppercased())\n\(exported)"]
        for section in sections {
            blocks.append(([section.title.uppercased()] + section.summary).joined(separator: "\n"))
            guard !section.days.isEmpty else { continue }
            // Pads the dates, so the entries start in one column.
            let width = section.days.map(\.date.count).max() ?? 0
            blocks.append(section.days.map { day in
                let padding = String(repeating: " ", count: width - day.date.count)
                let entries = day.entries.map { $0.isRecord ? "\($0.text) (PR)" : $0.text }
                return "\(day.date)\(padding)  \(entries.joined(separator: ", "))"
            }.joined(separator: "\n"))
        }
        return blocks.joined(separator: "\n\n") + "\n"
    }

    // MARK: - HTML

    var html: String {
        let body = sections.map { section in
            let summary = section.summary.map { "<p>\(Self.escaped($0))</p>" }.joined()
            let rows = section.days.map { day in
                let entries = day.entries.map { entry in
                    Self.escaped(entry.text) + (entry.isRecord ? " <b class=\"pr\">PR</b>" : "")
                }
                return "<tr><td class=\"date\">\(Self.escaped(day.date))</td><td>\(entries.joined(separator: ", "))</td></tr>"
            }.joined(separator: "\n")
            let table = rows.isEmpty ? "" : "<table>\n\(rows)\n</table>"
            return "<h2>\(Self.escaped(section.title))</h2>\n\(summary)\n\(table)"
        }.joined(separator: "\n")

        return """
        <!DOCTYPE html>
        <html><head><meta charset="utf-8"><title>\(Self.title)</title><style>
        body { font-family: -apple-system, Helvetica, Arial, sans-serif; font-size: 11pt; color: #111; margin: 0; }
        h1 { font-size: 20pt; margin: 0; }
        h2 { font-size: 14pt; margin: 22pt 0 4pt 0; page-break-after: avoid; }
        p { margin: 0 0 2pt 0; color: #555; }
        table { width: 100%; border-collapse: collapse; margin-top: 6pt; }
        tr { page-break-inside: avoid; }
        td { padding: 4pt 0; border-top: 0.5pt solid #ccc; vertical-align: top; }
        td.date { width: 95pt; color: #555; }
        .pr { color: #d6006c; }
        </style></head><body>
        <h1>\(Self.title)</h1>
        <p>\(Self.escaped(exported))</p>
        \(body)
        </body></html>
        """
    }

    private static func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}
