//
//  OneRepMaxMethodView.swift
//  GustavWeights
//
//  How the PR, the estimated one-rep max and the weights for a number of
//  reps are worked out. Picks the method of one exercise and shows its
//  explanation, the weights it recommends and the sources behind it.
//  Pushed from the detail (working weight) and from Exercise settings.
//

import SwiftUI
import GustavUICore
import SwiftData

struct OneRepMaxMethodView: View {
    @Bindable var exercise: Exercise

    /// Repetitions listed in Weight for reps.
    private let listedReps = Array(1...12) + [15, 20]

    private var method: OneRepMaxMethod { exercise.oneRepMaxMethod }

    var body: some View {
        List {
            if !exercise.weights.isEmpty {
                yourNumbersSection
            }
            methodSection
            aboutSection
            weightForRepsSection
            sourcesSection("SOURCES",
                           sources: method.sources,
                           footer: nil)
            sourcesSection("COMPARING THE METHODS",
                           sources: OneRepMaxLiterature.comparisons,
                           footer: "All methods assume the set went to failure. If you stopped with reps left, the estimate comes out lower than your real max.")
            sourcesSection("OTHER APPROACHES",
                           sources: OneRepMaxLiterature.otherApproaches,
                           footer: "They need more than a weight and reps, so the app doesn't offer them.")
        }
        .font(.gustavBody)
        .navigationTitle("One-rep max method")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.easeInOut(duration: 0.2), value: method)
    }

    // MARK: - Sections

    /// PR and the estimated one-rep max of this exercise, and how they differ.
    private var yourNumbersSection: some View {
        Section {
            HStack(alignment: .top) {
                stat("PR", value: exercise.unit.format(exercise.personalRecord))
                stat("EST. 1RM", value: exercise.unit.format(exercise.estimatedOneRepMax))
            }
            .padding(.vertical, 4)
        } header: {
            sectionHeader("YOUR NUMBERS")
        } footer: {
            footerText(yourNumbersFooter)
        }
    }

    private var yourNumbersFooter: String {
        var text = "PR is the heaviest weight you actually logged, the reps don't matter. The estimated one-rep max is the most you could lift once: the method below works it out from every entry and the best one counts, so 100 kg × 8 can beat a PR of 110 kg × 1."
        if let source = exercise.bestOneRepMaxEntry, let reps = source.reps, reps > 1 {
            text += " Yours comes from \(exercise.format(source)) on \(source.date.formatted(date: .abbreviated, time: .omitted))."
        }
        return text
    }

    /// One row per method, the selected one highlighted.
    private var methodSection: some View {
        Section {
            ForEach(OneRepMaxMethod.allCases) { option in
                methodRow(option)
            }
        } header: {
            sectionHeader("METHOD")
        } footer: {
            footerText("Only this exercise uses the method. The chart, the working weight and the weights below follow it. Brzycki is the default.")
        }
    }

    private func methodRow(_ option: OneRepMaxMethod) -> some View {
        let isSelected = option == method
        let select: () -> Void = {
            guard option != method else { return }
            exercise.oneRepMaxMethod = option
            Analytics.settingChanged("one_rep_max_method",
                                     value: option,
                                     hasEntries: !exercise.weights.isEmpty)
        }
        return GustavSelectableListRow(selected: isSelected) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: option.name)
                    Text(verbatim: option.formula)
                        .font(.chartLabel)
                        .foregroundStyle(Color.gustavNeutral)
                }
                Spacer()
            }
        }
        .onTapGesture(perform: select)
        .sensoryFeedback(.selection, trigger: isSelected) { _, selected in selected }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { select() }
    }

    /// Formula and explanation of the selected method.
    private var aboutSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: method.formula)
                    .font(.bodyNumber)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: method.explanation)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
        } header: {
            Text(verbatim: "ABOUT \(method.name.uppercased())")
                .font(.sectionHeader)
                .foregroundStyle(Color.gustavNeutral)
        } footer: {
            footerText("w = weight, r = reps. One rep is always the weight itself. Above \(method.maxReps) reps the method counts \(method.maxReps).")
        }
    }

    /// Share of the max and the weight for common rep counts.
    private var weightForRepsSection: some View {
        Section {
            HStack {
                columnTitle("REPS")
                columnTitle("% OF 1RM")
                if hasEstimate {
                    columnTitle("WEIGHT")
                }
            }
            .accessibilityHidden(true)
            ForEach(listedReps, id: \.self) { reps in
                weightRow(reps: reps)
            }
        } header: {
            sectionHeader("WEIGHT FOR REPS")
        } footer: {
            footerText(hasEstimate
                       ? "The most you should manage for that many reps to failure: your estimated one-rep max × the percentage. For sets you stop with reps left, start a little lighter."
                       : "Log an entry with reps and the weights for your max appear here.")
        }
    }

    private func weightRow(reps: Int) -> some View {
        let fraction = method.fraction(reps: reps)
        let percent = fraction.formatted(.percent.precision(.fractionLength(0)))
        let weight = exercise.unit.format(exercise.estimatedOneRepMax * fraction)
        // Counts above the method's range get the same share as its last one.
        let isCapped = reps > method.maxReps
        // VoiceOver reads the "≤" as words.
        let limit = isCapped ? "at most " : ""
        return HStack {
            Text(verbatim: "\(reps)")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: isCapped ? "≤ \(percent)" : percent)
                .frame(maxWidth: .infinity, alignment: .leading)
            if hasEstimate {
                Text(verbatim: isCapped ? "≤ \(weight)" : weight)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .font(.bodyNumber)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(reps) reps"))
        .accessibilityValue(Text(verbatim: hasEstimate ? "\(limit)\(percent), \(limit)\(weight)" : "\(limit)\(percent)"))
    }

    private func sourcesSection(_ title: LocalizedStringKey,
                                sources: [LiteratureSource],
                                footer: LocalizedStringKey?) -> some View {
        Section {
            ForEach(sources) { source in
                sourceRow(source)
            }
        } header: {
            sectionHeader(title)
        } footer: {
            if let footer {
                Text(footer)
                    .font(.sectionFooter)
                    .foregroundStyle(Color.gustavNeutral)
            }
        }
    }

    /// Title, summary and the full reference of one source.
    private func sourceRow(_ source: LiteratureSource) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: source.title.uppercased())
                .font(.sectionHeader)
            Text(verbatim: source.summary)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: source.citation)
                .font(.sectionFooter)
                .foregroundStyle(Color.gustavNeutral)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Helpers

    /// True when there is an estimated one-rep max to turn into weights.
    private var hasEstimate: Bool {
        exercise.estimatedOneRepMax > 0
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
        .accessibilityElement(children: .combine)
    }

    private func columnTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.sectionHeader)
            .foregroundStyle(Color.gustavNeutral)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.sectionHeader)
            .foregroundStyle(Color.gustavNeutral)
    }

    /// Footer text shown verbatim, it can contain "%".
    private func footerText(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.sectionFooter)
            .foregroundStyle(Color.gustavNeutral)
    }
}

#Preview {
    let container = try! ModelContainer(for: Exercise.self,
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let exercise = Exercise(name: "Bench press", tracksReps: true)
    container.mainContext.insert(exercise)
    exercise.weights = [Weight(value: 100, reps: 8), Weight(value: 110, reps: 1)]
    return NavigationStack {
        OneRepMaxMethodView(exercise: exercise)
    }
    .modelContainer(container)
}
