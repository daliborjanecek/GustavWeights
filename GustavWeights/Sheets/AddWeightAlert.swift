//
//  AddWeightAlert.swift
//  GustavWeights
//
//  Created by Dalibor Janeček on 16.03.2024.
//

import SwiftUI
import SwiftData

/// System alert with a number field for logging a new value (weight, reps or time).
/// When the exercise tracks repetitions, a second field asks for them.
/// Presented while `exercise` is not nil.
struct AddWeightAlert: ViewModifier {
    @Binding var exercise: Exercise?
    /// Where the alert was opened from, for analytics.
    var source: AddSource = .main
    
    @State private var text = ""
    @State private var repsText = ""
    
    func body(content: Content) -> some View {
        content
            .alert(exercise?.unit.addTitle ?? "Add weight", isPresented: isPresented, presenting: exercise) { exercise in
                TextField(exercise.unit.fieldPrompt, text: $text)
                    .keyboardType(exercise.unit.allowsDecimals ? .decimalPad : .numberPad)
                if exercise.usesReps {
                    TextField("Number of reps", text: $repsText)
                        .keyboardType(.numberPad)
                }
                Button("Save") {
                    save(to: exercise)
                }
                .disabled(!canSave(exercise))
                Button("Cancel", role: .cancel) {}
            } message: { exercise in
                Text(exercise.name)
            }
            .onChange(of: exercise?.persistentModelID) {
                // The reps usually stay the same between sets,
                // so start from the last logged ones.
                repsText = exercise?.lastReps.map { String($0) } ?? ""
            }
    }
    
    private var isPresented: Binding<Bool> {
        Binding(
            get: { exercise != nil },
            set: { isShown in
                if !isShown {
                    exercise = nil
                    // Start with an empty field next time.
                    text = ""
                    repsText = ""
                }
            }
        )
    }
    
    private func value(for exercise: Exercise) -> Double? {
        Self.parseWeight(text, allowsDecimals: exercise.unit.allowsDecimals)
    }
    
    /// Repetitions are optional: an empty field logs the weight without them.
    private func canSave(_ exercise: Exercise) -> Bool {
        guard value(for: exercise) != nil else { return false }
        guard exercise.usesReps, !repsText.trimmingCharacters(in: .whitespaces).isEmpty else { return true }
        return Self.parseReps(repsText) != nil
    }
    
    private func save(to exercise: Exercise) {
        guard canSave(exercise), let value = value(for: exercise) else { return }
        let reps = exercise.usesReps ? Self.parseReps(repsText) : nil
        // Before appending, while the PR and the last entry are the old ones.
        Analytics.weightAdded(to: exercise, value: value, reps: reps, source: source)
        exercise.weights.append(Weight(value: value, reps: reps))
    }
    
    /// A whole number of repetitions from 1 up, nil otherwise.
    static func parseReps(_ text: String) -> Int? {
        guard let reps = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)),
              reps >= 1, reps <= 999 else { return nil }
        return reps
    }
    
    /// Accepts both decimal separators ("62.5" and "62,5"),
    /// returns nil for empty, negative or invalid input
    /// and for decimals when the unit counts whole repetitions.
    static func parseWeight(_ text: String, allowsDecimals: Bool = true) -> Double? {
        let normalized = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite, value >= 0 else { return nil }
        guard allowsDecimals || value == value.rounded() else { return nil }
        return value
    }
}

extension View {
    /// Shows the add weight alert while `exercise` is not nil.
    func addWeightAlert(for exercise: Binding<Exercise?>, source: AddSource = .main) -> some View {
        modifier(AddWeightAlert(exercise: exercise, source: source))
    }
}
