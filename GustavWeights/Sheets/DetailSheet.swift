//
//  DetailSheet.swift
//  GustavWeights
//
//  Created by Dalibor Janeček on 16.03.2024.
//

import SwiftUI
import GustavUICore
import SwiftData
import Charts

struct DetailSheet: View {
    @Bindable var exercise: Exercise
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) var context
    
    @State private var showingDialog = false
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    ChartView(exercise: exercise)
                }
                
                if exercise.showsOneRepMax, exercise.estimatedOneRepMax > 0,
                   let source = exercise.bestOneRepMaxEntry {
                    Section {
                        PercentOfOneRepMaxView(oneRepMax: exercise.estimatedOneRepMax,
                                               source: source,
                                               unit: exercise.unit)
                    } header: {
                        sectionHeader("WORKING WEIGHT")
                    } footer: {
                        // Verbatim: "%" in a localized key could be read as a format specifier.
                        Text(verbatim: "100 % is your estimated one-rep max: the most you could lift once, worked out from the best of all your entries. It uses the Brzycki formula: one-rep max = weight × 36 ÷ (37 − reps). Turned around, a weight you can lift 5 times is about 89 % of your max, 8 times about 80 % and 10 times about 75 %. The estimate can be higher than your PR, which is the heaviest weight you actually logged. It is most accurate up to about 10 reps, treat higher counts as a rough guide.")
                            .font(.sectionFooter)
                            .foregroundStyle(Color.gustavNeutral)
                    }
                }
                
                if !exercise.weights.isEmpty {
                    Section {
                        ForEach(sortedWeights) { weight in
                            NavigationLink {
                                EditWeightSheet(weight: weight,
                                                unit: exercise.unit,
                                                showsReps: exercise.usesReps)
                            } label: {
                                historyRow(weight)
                            }
                        }
                        .onDelete { indexSet in
                            let weightsToDelete = indexSet.map { sortedWeights[$0] }
                            for weight in weightsToDelete {
                                exercise.weights.removeAll { $0 == weight }
                                context.delete(weight)
                            }
                        }
                    } header: {
                        sectionHeader("HISTORY")
                    } footer: {
                        Text("Tap an entry to edit it, swipe left to delete it.")
                            .font(.sectionFooter)
                            .foregroundStyle(Color.gustavNeutral)
                    }
                }
                
                Section {
                    NavigationLink {
                        ExerciseSettingsView(exercise: exercise)
                    } label: {
                        Text("Exercise settings")
                    }
                    NavigationLink {
                        ReorderExercisesView()
                    } label: {
                        Text("Reorder exercises")
                    }
                    Button(action: {
                        showingDialog = true
                    }, label: {
                        Text("Delete exercise").foregroundStyle(.red)
                    })
                } header: {
                    sectionHeader("EXERCISE")
                }
            }
            .navigationTitle(exercise.name.uppercased())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            })
            .font(.gustavBody)
            .tint(Color.gustavNavigationItemsColor)
            .confirmationDialog("Do you really want to delete the exercise?",
                                isPresented: $showingDialog,
                                titleVisibility: .visible) {
                Button("Yes, delete", role: .destructive) {
                    context.delete(exercise)
                    dismiss()
                }
                
            }
        }
    }
    
    /// Newest entries first.
    private var sortedWeights: [Weight] {
        exercise.weights.sorted { $0.date > $1.date }
    }
    
    private func historyRow(_ weight: Weight) -> some View {
        HStack {
            Text(weight.date.formatted(.dateTime.day().month().year()))
            Spacer()
            if weight.value == exercise.personalRecord {
                Text("PR")
                    .font(.sectionHeader)
                    .foregroundStyle(Color.gustavWhite)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.gustavPink, in: Capsule())
                    .accessibilityLabel("Personal record")
            }
            Text(valueText(weight))
                .font(.bodyNumber)
        }
    }
    
    /// "100 kg", or "100 kg × 8" when the entry has repetitions.
    private func valueText(_ weight: Weight) -> String {
        let value = exercise.unit.format(weight.value)
        guard exercise.usesReps, let reps = weight.reps else { return value }
        return "\(value) × \(reps)"
    }
    
    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.sectionHeader)
            .foregroundStyle(Color.gustavNeutral)
    }
}
