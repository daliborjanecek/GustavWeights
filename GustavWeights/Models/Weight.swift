//
//  Weight.swift
//  GustavWeights
//
//  Created by Dalibor Janeček on 10.03.2024.
//

import Foundation
import SwiftData

@Model
class Weight {
    var date: Date
    var value: Double
    /// How many times the weight was lifted, nil when not logged
    /// (entries from before repetitions existed, or exercises that don't track them).
    /// Counts as a single repetition in the one-rep max estimate.
    var reps: Int? = nil
    
    init(value: Double, reps: Int? = nil, date: Date = .now) {
        self.date = date
        self.value = value
        self.reps = reps
    }
}
