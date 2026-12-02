//
//  OneRepMax.swift
//  GustavWeights
//
//  Estimates of the one-rep max (1RM): the heaviest weight you could
//  lift once, worked out from a lighter weight lifted several times.
//

import Foundation

/// The Brzycki formula: 1RM = weight × 36 / (37 − reps).
///
/// Turned around, a weight you can lift `reps` times is
/// (37 − reps) / 36 of your one-rep max: 8 reps ≈ 80 %, 10 reps ≈ 75 %.
/// It is most accurate up to about 10 repetitions.
enum OneRepMax {
    /// Above this the formula grows out of proportion (it divides by zero
    /// at 37), so higher counts are estimated as this many.
    static let maxEstimatedReps = 20

    /// Estimated one-rep max from `weight` lifted `reps` times.
    /// A missing or single repetition is the weight itself.
    static func estimate(weight: Double, reps: Int?) -> Double {
        weight / fraction(reps: reps ?? 1)
    }

    /// Estimated one-rep max of a logged entry.
    static func estimate(_ entry: Weight) -> Double {
        estimate(weight: entry.value, reps: entry.reps)
    }

    /// Share of the one-rep max (0–1) that can be lifted `reps` times.
    static func fraction(reps: Int) -> Double {
        let reps = min(max(reps, 1), maxEstimatedReps)
        return Double(37 - reps) / 36
    }

    /// About how many times a weight of `fraction` (0–1) of the
    /// one-rep max can be lifted, at least once.
    static func reps(atFraction fraction: Double) -> Int {
        max(Int((37 - 36 * fraction).rounded()), 1)
    }
}
