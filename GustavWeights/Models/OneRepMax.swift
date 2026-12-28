//
//  OneRepMax.swift
//  GustavWeights
//
//  Estimates of the one-rep max (1RM): the heaviest weight you could
//  lift once, worked out from a lighter weight lifted several times.
//  Each exercise picks its own method (`Exercise.oneRepMaxMethod`),
//  the explanations and sources are in `OneRepMaxSources.swift`.
//
//      let method = OneRepMaxMethod.brzycki
//      method.estimate(weight: 100, reps: 8)   // 124.1
//      method.fraction(reps: 8)                // 0.806 – 8 reps ≈ 80 % of the max
//      method.reps(atFraction: 0.75)           // 10
//

import Foundation

/// A way of estimating the one-rep max from a weight and the number of
/// repetitions it was lifted. All of them assume the set went to failure.
enum OneRepMaxMethod: String, CaseIterable, Identifiable {
    case brzycki
    case epley
    case lander
    case lombardi
    case mayhew
    case oConner
    case wathen
    case nscaTable

    /// Brzycki, the only formula of the app before a method could be picked.
    static let defaultMethod = OneRepMaxMethod.brzycki

    var id: String { rawValue }

    /// Highest repetitions the method is used for, higher counts are
    /// estimated as this many. The straight-line formulas grow out of
    /// proportion above 20 (Brzycki divides by zero at 37), the NSCA
    /// table ends at 15.
    var maxReps: Int {
        self == .nscaTable ? 15 : 20
    }

    // MARK: - Estimates

    /// Estimated one-rep max from `weight` lifted `reps` times.
    /// A missing or single repetition is the weight itself.
    func estimate(weight: Double, reps: Int?) -> Double {
        weight / fraction(reps: reps ?? 1)
    }

    /// Estimated one-rep max of a logged entry.
    func estimate(_ entry: Weight) -> Double {
        estimate(weight: entry.value, reps: entry.reps)
    }

    /// Share of the one-rep max (0–1) that can be lifted `reps` times.
    /// Gets smaller with every extra repetition.
    func fraction(reps: Int) -> Double {
        let reps = min(max(reps, 1), maxReps)
        // A single repetition is the weight itself, whatever the formula
        // gives (e.g. Epley would add 1/30), so the estimate is never
        // lower than the PR.
        guard reps > 1 else { return 1 }
        let r = Double(reps)
        switch self {
        case .brzycki:
            return (37 - r) / 36
        case .epley:
            return 1 / (1 + r / 30)
        case .lander:
            return (101.3 - 2.67123 * r) / 100
        case .lombardi:
            return 1 / pow(r, 0.10)
        case .mayhew:
            return (52.2 + 41.9 * exp(-0.055 * r)) / 100
        case .oConner:
            return 1 / (1 + 0.025 * r)
        case .wathen:
            return (48.8 + 53.8 * exp(-0.075 * r)) / 100
        case .nscaTable:
            return Self.nscaFraction(reps: reps)
        }
    }

    /// About how many times a weight of `fraction` (0–1) of the
    /// one-rep max can be lifted: the count whose share is closest,
    /// at least 1 and at most `maxReps`.
    func reps(atFraction fraction: Double) -> Int {
        let counts = 1...maxReps
        return counts.min { a, b in
            abs(self.fraction(reps: a) - fraction) < abs(self.fraction(reps: b) - fraction)
        } ?? 1
    }

    /// True when `fraction` is lighter than the method covers:
    /// it could be lifted more than `maxReps` times.
    func isBeyondMaxReps(atFraction fraction: Double) -> Bool {
        fraction < self.fraction(reps: maxReps) - 0.005
    }

    // MARK: - NSCA table

    /// Percentages of the one-rep max for 1–12 and 15 repetitions from the
    /// NSCA textbook (Essentials of Strength Training and Conditioning).
    static let nscaPercentages: [Int: Double] = [
        1: 1.00, 2: 0.95, 3: 0.93, 4: 0.90, 5: 0.87, 6: 0.85,
        7: 0.83, 8: 0.80, 9: 0.77, 10: 0.75, 11: 0.70, 12: 0.67,
        15: 0.65
    ]

    /// Share from the NSCA table, 13 and 14 reps in a straight line
    /// between 12 and 15, more than 15 as 15.
    private static func nscaFraction(reps: Int) -> Double {
        let reps = min(max(reps, 1), 15)
        if let fraction = nscaPercentages[reps] {
            return fraction
        }
        let low = nscaPercentages[12]!, high = nscaPercentages[15]!
        return low + (high - low) * Double(reps - 12) / 3
    }
}
