//
//  PercentOfOneRepMaxView.swift
//  GustavWeights
//
//  Slider in the exercise detail: pick a percentage of the estimated
//  one-rep max and see the weight it means and about how many reps
//  it can be lifted.
//

import SwiftUI
import GustavUICore
import SwiftData

struct PercentOfOneRepMaxView: View {
    /// The estimated one-rep max, 100 % of the slider.
    let oneRepMax: Double
    /// The entry the estimate comes from, shown so it is clear where 100 % comes from.
    let source: Weight
    let unit: ExerciseUnit
    /// The exercise's method, it turns a percentage into reps.
    let method: OneRepMaxMethod

    /// Percentage of the one-rep max, 80 % is a typical working weight for 8 reps.
    @State private var percent = 80.0

    private var fraction: Double { percent / 100 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            baseRow
            HStack(alignment: .top) {
                stat("OF 1RM", value: fraction.formatted(.percent.precision(.fractionLength(0))))
                stat("WEIGHT", value: unit.format(oneRepMax * fraction))
                stat("REPS", value: repsText)
            }
            Slider(value: $percent, in: 50...100, step: 5) {
                Text("Percentage of estimated one-rep max")
            } minimumValueLabel: {
                Text(0.5.formatted(.percent)).font(.chartLabel)
            } maximumValueLabel: {
                Text(1.0.formatted(.percent)).font(.chartLabel)
            }
            .tint(Color.gustavPink)
            .foregroundStyle(Color.gustavNeutral)
            .sensoryFeedback(.selection, trigger: percent)
            .accessibilityValue(accessibilityText)
        }
        .padding(.vertical, 8)
    }

    /// "~8", or "15+" when the weight is lighter than the method covers.
    private var repsText: String {
        if method.isBeyondMaxReps(atFraction: fraction) {
            return "\(method.maxReps)+"
        }
        return "~\(method.reps(atFraction: fraction))"
    }

    /// The weight and reps read by VoiceOver, same limits as `repsText`.
    private var accessibilityText: String {
        let weight = unit.format(oneRepMax * fraction)
        if method.isBeyondMaxReps(atFraction: fraction) {
            return String(localized: "\(weight), more than \(method.maxReps) reps")
        }
        return String(localized: "\(weight), about \(method.reps(atFraction: fraction)) reps")
    }

    /// What 100 % is and which entry it was estimated from.
    private var baseRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("ESTIMATED ONE-REP MAX = 100 %")
                .font(.sectionHeader)
                .foregroundStyle(Color.gustavNeutral)
            HStack(alignment: .firstTextBaseline) {
                Text(unit.format(oneRepMax))
                    .font(.statValue)
                Text(sourceText)
                    .font(.sectionFooter)
                    .foregroundStyle(Color.gustavNeutral)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "from 100 kg × 8 on 12 Nov 2026", or the PR itself when it was a single rep.
    private var sourceText: String {
        let date = source.date.formatted(date: .abbreviated, time: .omitted)
        if let reps = source.reps, reps > 1 {
            return String(localized: "from \(unit.format(source.value)) × \(reps) on \(date)")
        }
        return String(localized: "your PR from \(date)")
    }

    private func stat(_ title: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.sectionHeader)
                .foregroundStyle(Color.gustavNeutral)
            Text(value)
                .font(.statValue)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    List {
        PercentOfOneRepMaxView(oneRepMax: 124.1,
                               source: Weight(value: 100, reps: 8),
                               unit: .kilograms,
                               method: .brzycki)
    }
    .modelContainer(for: Exercise.self, inMemory: true)
}
