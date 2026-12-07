//
//  EditWeightSheet.swift
//  GustavWeights
//
//  Created by Dalibor Janeček on 16.03.2024.
//

import SwiftUI
import SwiftData
import GustavUICore

struct EditWeightSheet: View {
    @Bindable var weight: Weight
    /// The exercise the entry belongs to.
    let exercise: Exercise
    @Environment(\.dismiss) private var dismiss
    @Query(sort: Exercise.sortOrder) private var exercises: [Exercise]

    /// Set to the entry while the exercise picker for moving it is shown.
    @State private var entryToMove: Weight?

    /// Value, reps and date when the screen opened, to report what was edited.
    @State private var original: (value: Double, reps: Int?, date: Date)?

    private var unit: ExerciseUnit { exercise.unit }

    /// Every exercise except the one the entry is in.
    private var otherExercises: [Exercise] {
        exercises.filter { $0 != exercise }
    }

    // Pushed from DetailSheet's NavigationStack, so it has no stack of its own.
    var body: some View {
        Form {
            Section {
                HStack {
                    TextField("Value", value: $weight.value, format: .number)
                        .keyboardType(unit.allowsDecimals ? .decimalPad : .numberPad)
                        .font(.bodyNumber)
                    Text(unit.symbol)
                        .foregroundStyle(Color.gustavNeutral)
                }
                if exercise.usesReps {
                    HStack {
                        TextField("Reps", value: $weight.reps, format: .number)
                            .keyboardType(.numberPad)
                            .font(.bodyNumber)
                        Text("reps")
                            .foregroundStyle(Color.gustavNeutral)
                    }
                    .onChange(of: weight.reps) {
                        // Zero or less means no repetitions logged.
                        if let reps = weight.reps, reps < 1 {
                            weight.reps = nil
                        }
                    }
                }
                // Lets you fix the date of an entry or log a session afterwards.
                DatePicker("Date",
                           selection: $weight.date,
                           in: ...Date.now,
                           displayedComponents: [.date, .hourAndMinute])
            }

            if !otherExercises.isEmpty {
                Section {
                    Button {
                        entryToMove = weight
                    } label: {
                        HStack {
                            Text("Move to exercise")
                            Spacer()
                            Image(systemName: "arrow.right.circle")
                        }
                    }
                } footer: {
                    Text("Logged it under the wrong exercise? Move the entry to the right one.")
                        .font(.sectionFooter)
                        .foregroundStyle(Color.gustavNeutral)
                }
            }
        }
        .font(.gustavBody)
        .onAppear {
            if original == nil {
                original = (weight.value, weight.reps, weight.date)
            }
        }
        .onDisappear {
            guard let original else { return }
            Analytics.weightEdited(unit: unit,
                                   valueChanged: weight.value != original.value,
                                   repsChanged: weight.reps != original.reps,
                                   dateChanged: weight.date != original.date)
            self.original = nil
        }
        .navigationTitle("Edit entry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(content: {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Done") {
                    dismiss()
                }
            }
        })
        .moveEntryDialog(entry: $entryToMove, from: exercise, targets: exercises, source: .edit) {
            // The entry is no longer in this exercise's history, go back to it.
            dismiss()
        }
    }
}

/// Picker of the exercise to move an entry to, shown while `entry` is not nil.
/// The entry moves with its date and reps; the PR and chart of both
/// exercises follow. Used by the swipe action in the history and by Edit entry.
struct MoveEntryDialog: ViewModifier {
    @Binding var entry: Weight?
    /// The exercise the entry is in now.
    let exercise: Exercise
    /// All exercises, the current one is left out.
    let targets: [Exercise]
    /// Where the picker was opened from, for analytics.
    let source: MoveSource
    var onMove: () -> Void = {}

    private var otherExercises: [Exercise] {
        targets.filter { $0 != exercise }
    }

    func body(content: Content) -> some View {
        content
            .confirmationDialog(title,
                                isPresented: isPresented,
                                titleVisibility: .visible,
                                presenting: entry) { entry in
                ForEach(otherExercises) { target in
                    Button(buttonTitle(for: target)) {
                        move(entry, to: target)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                if otherExercises.contains(where: { $0.unit != exercise.unit }) {
                    Text("Values are not converted between units.")
                }
            }
    }

    private var title: String {
        guard let entry else { return "" }
        return String(localized: "Move \(exercise.format(entry)) to")
    }

    /// The name, with the unit when it differs, e.g. "Run (s)".
    private func buttonTitle(for target: Exercise) -> String {
        target.unit == exercise.unit
            ? target.name
            : "\(target.name) (\(target.unit.symbol))"
    }

    private var isPresented: Binding<Bool> {
        Binding(
            get: { entry != nil },
            set: { if !$0 { entry = nil } }
        )
    }

    private func move(_ entry: Weight, to target: Exercise) {
        exercise.weights.removeAll { $0 == entry }
        target.weights.append(entry)
        Analytics.weightMoved(from: exercise, to: target, source: source)
        self.entry = nil
        onMove()
    }
}

extension View {
    /// Shows the exercise picker for moving `entry` while it is not nil.
    func moveEntryDialog(entry: Binding<Weight?>,
                         from exercise: Exercise,
                         targets: [Exercise],
                         source: MoveSource,
                         onMove: @escaping () -> Void = {}) -> some View {
        modifier(MoveEntryDialog(entry: entry, exercise: exercise, targets: targets,
                                 source: source, onMove: onMove))
    }
}
