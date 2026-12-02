//
//  PercentOfPRView.swift
//  GustavWeights
//
//  Slider in the exercise detail: pick a percentage of the PR and see
//  the weight it means and about how many reps it can be lifted.
//

import SwiftUI
import GustavUICore

struct PercentOfPRView: View {
    let personalRecord: Double
    let unit: ExerciseUnit

    /// Percentage of the PR, 80 % is a typical working weight for 8 reps.
    @State private var percent = 80.0

    private var fraction: Double { percent / 100 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                stat("OF PR", value: fraction.formatted(.percent.precision(.fractionLength(0))))
                stat("WEIGHT", value: unit.format(personalRecord * fraction))
                stat("REPS", value: "~\(OneRepMax.reps(atFraction: fraction))")
            }
            Slider(value: $percent, in: 50...100, step: 5) {
                Text("Percentage of PR")
            } minimumValueLabel: {
                Text(0.5.formatted(.percent)).font(.chartLabel)
            } maximumValueLabel: {
                Text(1.0.formatted(.percent)).font(.chartLabel)
            }
            .tint(Color.gustavPink)
            .foregroundStyle(Color.gustavNeutral)
            .sensoryFeedback(.selection, trigger: percent)
            .accessibilityValue("\(unit.format(personalRecord * fraction)), about \(OneRepMax.reps(atFraction: fraction)) reps")
        }
        .padding(.vertical, 8)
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
        PercentOfPRView(personalRecord: 100, unit: .kilograms)
    }
}
