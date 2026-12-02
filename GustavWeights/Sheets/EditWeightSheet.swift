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

    /// Exercise picked in the Move menu, waiting for confirmation.
    @State private var moveTarget: Exercise?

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
                    Menu {
                        ForEach(otherExercises) { target in
                            Button(target.name) {
                                moveTarget = target
                            }
                        }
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
        .navigationTitle("Edit entry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(content: {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Done") {
                    dismiss()
                }
            }
        })
        .confirmationDialog(moveTitle,
                            isPresented: isConfirmingMove,
                            titleVisibility: .visible,
                            presenting: moveTarget) { target in
            Button("Move") {
                move(to: target)
            }
            Button("Cancel", role: .cancel) {}
        } message: { target in
            if target.unit != unit {
                Text("\(target.name) is in \(target.unit.symbol). The value is not converted.")
            }
        }
    }

    private var moveTitle: String {
        guard let target = moveTarget else { return "" }
        return String(localized: "Move \(unit.format(weight.value)) to \(target.name)?")
    }

    private var isConfirmingMove: Binding<Bool> {
        Binding(
            get: { moveTarget != nil },
            set: { if !$0 { moveTarget = nil } }
        )
    }

    /// Moves the entry with its date and reps; the PR and chart of both
    /// exercises follow. The entry is no longer in this exercise's history,
    /// so go back to it.
    private func move(to target: Exercise) {
        exercise.weights.removeAll { $0 == weight }
        target.weights.append(weight)
        moveTarget = nil
        dismiss()
    }
}
