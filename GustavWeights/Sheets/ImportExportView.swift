//
//  ImportExportView.swift
//  GustavWeights
//
//  Saves the whole log or one exercise to a CSV file and adds entries from one.
//  A picked file is only read at first: the screen shows what it would add
//  and nothing changes until the user confirms. Pushed from the detail.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import GustavUICore

struct ImportExportView: View {
    /// The exercise whose detail is open, it can be exported on its own.
    let exercise: Exercise

    @Query(sort: Exercise.sortOrder) private var exercises: [Exercise]
    @Environment(\.modelContext) private var context

    @State private var isExporting = false
    /// Put together when one of the export buttons is tapped.
    @State private var exportedFile: LogDocument?
    @State private var exportFilename = ""
    @State private var exportScope = ExportScope.all
    @State private var exportedEntryCount = 0
    @State private var isPickingFile = false
    /// The picked file, until it is imported or cancelled.
    @State private var pickedFile: LogFile.Contents?
    /// How the last import or export went.
    @State private var message: String?

    var body: some View {
        List {
            exportSection
            importSection
            if let pickedFile {
                previewSection(pickedFile)
            }
            if let message {
                Section {
                    Text(verbatim: message)
                }
            }
        }
        .font(.gustavBody)
        .navigationTitle("Import and export")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Export

    private var exportSection: some View {
        Section {
            Button("Export all exercises") {
                export(exercises, scope: .all)
            }
            // On one of the two buttons, it serves both.
            .fileExporter(isPresented: $isExporting,
                          document: exportedFile,
                          contentType: .commaSeparatedText,
                          defaultFilename: exportFilename) { result in
                switch result {
                case .success:
                    message = String(localized: "The file was saved.")
                    Analytics.logExported(exportScope, entryCount: exportedEntryCount)
                case .failure(let error):
                    message = error.localizedDescription
                }
            }
            Button("Export only \(exercise.name)") {
                export([exercise], scope: .one)
            }
        } header: {
            sectionHeader("EXPORT")
        } footer: {
            sectionFooter("Saves the exercises with their settings and entries to a CSV file. Keep it as a backup, open it in Numbers or Excel, or import it on another iPhone.")
        }
    }

    /// Puts the file together and opens the system save dialog.
    private func export(_ exported: [Exercise], scope: ExportScope) {
        message = nil
        exportedFile = LogDocument(text: LogFile.csv(exported.map(\.logged)))
        exportFilename = LogFile.filename(exerciseName: scope == .one ? exercise.name : nil)
        exportScope = scope
        exportedEntryCount = exported.reduce(0) { $0 + $1.weights.count }
        isExporting = true
    }

    // MARK: - Import

    private var importSection: some View {
        Section {
            Button("Import from a file") {
                message = nil
                pickedFile = nil
                isPickingFile = true
            }
            .fileImporter(isPresented: $isPickingFile,
                          allowedContentTypes: [.commaSeparatedText, .plainText]) { result in
                read(result)
            }
        } header: {
            sectionHeader("IMPORT")
        } footer: {
            sectionFooter("Adds entries from an exported file. Nothing in the app is deleted or overwritten, and entries you already have are skipped.")
        }
    }

    private func read(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            // Files outside the app are readable only between these calls.
            let isScoped = url.startAccessingSecurityScopedResource()
            defer {
                if isScoped {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            pickedFile = try LogFile.contents(of: Data(contentsOf: url))
        } catch LogFileError.notText {
            message = String(localized: "This file can't be read. Save it as CSV in UTF-8 and try again.")
        } catch LogFileError.missingColumns(let columns) {
            message = String(localized: "This isn't a Gustav Weights file, these columns are missing: \(columns.joined(separator: ", ")).")
        } catch {
            message = error.localizedDescription
        }
    }

    /// What the picked file would add, and the button that adds it.
    private func previewSection(_ file: LogFile.Contents) -> some View {
        let plan = makePlan(for: file)
        return Section {
            countRow("New entries", plan.newEntryCount)
            countRow("New exercises", plan.newExerciseCount)
            if plan.duplicateCount > 0 {
                countRow("Already in the app", plan.duplicateCount)
            }
            if !file.invalidRows.isEmpty {
                countRow("Unreadable rows", file.invalidRows.count)
            }
            if !plan.isEmpty {
                Button("Import") {
                    add(file)
                }
            }
            Button("Cancel", role: .cancel) {
                pickedFile = nil
            }
        } header: {
            sectionHeader("THIS FILE")
        } footer: {
            Text(verbatim: previewNotes(plan, invalidRows: file.invalidRows))
                .font(.sectionFooter)
                .foregroundStyle(Color.gustavNeutral)
        }
    }

    private func previewNotes(_ plan: LogImport, invalidRows: [Int]) -> String {
        var notes: [String] = []
        if plan.isEmpty && plan.exercisesOverLimit.isEmpty {
            notes.append(String(localized: "There is nothing new to import."))
        }
        if !plan.exercisesOverLimit.isEmpty {
            let names = plan.exercisesOverLimit.joined(separator: ", ")
            notes.append(String(localized: "The app holds up to \(ContentView.maxExercises) exercises, so these will be left out: \(names). Delete an exercise and import the file again to add them."))
        }
        if !invalidRows.isEmpty {
            // A few are enough to find the problem in the file.
            let rows = invalidRows.prefix(5).map { String($0) }.joined(separator: ", ")
            let more = invalidRows.count > 5 ? ", …" : ""
            notes.append(String(localized: "Rows that can't be read will be left out: \(rows + more)."))
        }
        return notes.joined(separator: "\n\n")
    }

    private func makePlan(for file: LogFile.Contents) -> LogImport {
        LogImport(file: file.exercises,
                  existing: exercises.map(\.logged),
                  maxExercises: ContentView.maxExercises)
    }

    private func add(_ file: LogFile.Contents) {
        let plan = makePlan(for: file)
        let existing = exercises
        var nextOrder = (existing.map(\.order).max() ?? -1) + 1
        var imported: [Exercise] = []

        for item in plan.items {
            let exercise: Exercise
            switch item.target {
            case .existing(let index):
                exercise = existing[index]
            case .new:
                exercise = Exercise(name: item.exercise.name, order: nextOrder)
                nextOrder += 1
                context.insert(exercise)
            }
            if item.takesSettings {
                exercise.unit = item.exercise.unit
                exercise.higherIsBetter = item.exercise.higherIsBetter
                exercise.tracksReps = item.exercise.tracksReps
                exercise.oneRepMaxMethod = item.exercise.method
            }
            exercise.weights.append(contentsOf: item.exercise.entries.map {
                Weight(value: $0.value, reps: $0.reps, date: $0.date)
            })
            imported.append(exercise)
        }
        if plan.takesOrder {
            let others = existing.filter { !imported.contains($0) }
            for (index, exercise) in (imported + others).enumerated() {
                exercise.order = index
            }
        }

        pickedFile = nil
        do {
            try context.save()
            message = String(localized: "Imported. New entries: \(plan.newEntryCount), new exercises: \(plan.newExerciseCount).")
            Analytics.logImported(plan, invalidRowCount: file.invalidRows.count)
        } catch {
            context.rollback()
            message = error.localizedDescription
        }
    }

    // MARK: - Helpers

    private func countRow(_ title: LocalizedStringKey, _ count: Int) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(verbatim: String(count))
                .font(.bodyNumber)
        }
        .accessibilityElement(children: .combine)
    }

    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.sectionHeader)
            .foregroundStyle(Color.gustavNeutral)
    }

    private func sectionFooter(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.sectionFooter)
            .foregroundStyle(Color.gustavNeutral)
    }
}

/// The exported CSV for the system save dialog.
struct LogDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.commaSeparatedText]

    let text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        text = String(decoding: data, as: UTF8.self)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

extension Exercise {
    /// Plain copy for the export and for comparing with an imported file.
    var logged: LoggedExercise {
        LoggedExercise(name: name,
                       unit: unit,
                       higherIsBetter: higherIsBetter,
                       tracksReps: tracksReps,
                       method: oneRepMaxMethod,
                       entries: weights.map { LoggedEntry(date: $0.date, value: $0.value, reps: $0.reps) })
    }
}

#Preview {
    let container = try! ModelContainer(for: Exercise.self,
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let exercise = Exercise(name: "Bench press")
    container.mainContext.insert(exercise)
    return NavigationStack {
        ImportExportView(exercise: exercise)
    }
    .modelContainer(container)
}
