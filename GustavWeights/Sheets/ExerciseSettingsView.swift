//
//  ExerciseSettingsView.swift
//  GustavWeights
//
//  Name, unit, direction and repetitions of an exercise. The same fields are used
//  when adding a new exercise and when editing one in the detail.
//

import SwiftUI
import GustavUICore

/// Form sections for the exercise settings. Put them inside a `Form`.
struct ExerciseSettingsFields: View {
    @Binding var name: String
    @Binding var unit: ExerciseUnit
    @Binding var higherIsBetter: Bool
    @Binding var tracksReps: Bool
    /// True for an existing exercise: changing its unit doesn't convert logged values.
    var hasEntries = false
    /// Puts the cursor into the name field right away (new exercise).
    var focusesName = false

    @FocusState private var isNameFocused: Bool

    var body: some View {
        Section {
            TextField("Exercise name", text: $name)
                .autocorrectionDisabled(true)
                .textInputAutocapitalization(.words)
                .focused($isNameFocused)
        } header: {
            sectionHeader("NAME")
        }
        .task {
            guard focusesName else { return }
            // Focusing during the sheet's presentation animation is ignored.
            try? await Task.sleep(for: .milliseconds(400))
            isNameFocused = true
        }

        Section {
            ForEach(ExerciseUnit.allCases) { option in
                optionRow(option.title, isSelected: unit == option) {
                    unit = option
                }
            }
        } header: {
            sectionHeader("UNIT")
        } footer: {
            sectionFooter(hasEntries
                          ? "Use Repetitions for exercises like pull-ups. Changing the unit only relabels the logged entries, it doesn't convert them."
                          : "Use Repetitions for exercises like pull-ups, where only the count matters.")
        }

        Section {
            optionRow("Higher is better", isSelected: higherIsBetter) {
                higherIsBetter = true
            }
            optionRow("Lower is better", isSelected: !higherIsBetter) {
                higherIsBetter = false
            }
        } header: {
            sectionHeader("BETTER RESULT")
        } footer: {
            sectionFooter("Decides which entry is your PR. Choose Lower is better e.g. for the time of a run.")
        }

        // Repetitions next to a number of reps or a time make no sense.
        if unit.isWeight {
            Section {
                Toggle("Log reps", isOn: $tracksReps)
                    .tint(Color.gustavPink)
            } header: {
                sectionHeader("REPETITIONS")
            } footer: {
                sectionFooter("Log how many times you lifted the weight. 3 reps at 100 kg is not the same as 12. Turn it off where only the weight matters.")
            }
        }
    }

    /// Option row from GustavUI, the selected one is highlighted.
    private func optionRow(_ title: LocalizedStringKey,
                           isSelected: Bool,
                           action: @escaping () -> Void) -> some View {
        GustavSelectableListRow(selected: isSelected) {
            HStack {
                Text(title)
                Spacer()
            }
        }
        .onTapGesture(perform: action)
        .sensoryFeedback(.selection, trigger: isSelected) { _, selected in selected }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { action() }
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

/// Settings of an existing exercise, pushed from the detail sheet.
/// Changes are saved right away.
struct ExerciseSettingsView: View {
    @Bindable var exercise: Exercise

    @State private var name = ""
    /// Name when the screen opened. A rename is reported once on leaving,
    /// not on every keystroke.
    @State private var originalName: String?

    var body: some View {
        Form {
            ExerciseSettingsFields(name: $name,
                                   unit: $exercise.unit,
                                   higherIsBetter: $exercise.higherIsBetter,
                                   tracksReps: $exercise.tracksReps,
                                   hasEntries: !exercise.weights.isEmpty)
            // Only where the detail shows the estimate: weights with reps, heavier is better.
            if exercise.showsOneRepMax {
                Section {
                    NavigationLink {
                        OneRepMaxMethodView(exercise: exercise)
                    } label: {
                        HStack {
                            Text("Method")
                            Spacer()
                            Text(verbatim: exercise.oneRepMaxMethod.name)
                                .foregroundStyle(Color.gustavNeutral)
                        }
                    }
                } header: {
                    Text("ONE-REP MAX")
                        .font(.sectionHeader)
                        .foregroundStyle(Color.gustavNeutral)
                } footer: {
                    Text("How the most you could lift once is estimated from your weights and reps.")
                        .font(.sectionFooter)
                        .foregroundStyle(Color.gustavNeutral)
                }
            }
        }
        .font(.gustavBody)
        .navigationTitle("Exercise settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            name = exercise.name
            if originalName == nil {
                originalName = exercise.name
            }
        }
        .onDisappear {
            if let originalName, exercise.name != originalName {
                Analytics.settingChanged("name", value: "renamed", hasEntries: !exercise.weights.isEmpty)
            }
            originalName = nil
        }
        .onChange(of: exercise.unit) { _, unit in
            Analytics.settingChanged("unit", value: unit, hasEntries: !exercise.weights.isEmpty)
        }
        .onChange(of: exercise.higherIsBetter) { _, higherIsBetter in
            Analytics.settingChanged("higher_is_better", value: higherIsBetter, hasEntries: !exercise.weights.isEmpty)
        }
        .onChange(of: exercise.tracksReps) { _, tracksReps in
            Analytics.settingChanged("tracks_reps", value: tracksReps, hasEntries: !exercise.weights.isEmpty)
        }
        .onChange(of: name) {
            // Never store an empty name, the card would be blank.
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                exercise.name = trimmed
            }
        }
    }
}
