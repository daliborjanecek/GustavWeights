//
//  OneRepMaxSources.swift
//  GustavWeights
//
//  Names, formulas, explanations and sources of the one-rep max methods,
//  shown on the One-rep max method screen. The same in Czech, with notes
//  on how the numbers were compared, is in `GustavWeights-1RM.md`.
//
//  The texts contain "%", so views show them verbatim, not as
//  localized keys where "%" could be read as a format specifier.
//

import Foundation

/// A publication the app relies on, with a short summary of what it says.
struct LiteratureSource: Identifiable {
    /// Short label: authors and year.
    let title: String
    /// Full reference.
    let citation: String
    /// What the source says and what it means for the app.
    let summary: String

    var id: String { citation }
}

extension OneRepMaxMethod {
    /// Name in the picker.
    var name: String {
        switch self {
        case .brzycki: "Brzycki"
        case .epley: "Epley"
        case .lander: "Lander"
        case .lombardi: "Lombardi"
        case .mayhew: "Mayhew et al."
        case .oConner: "O'Conner et al."
        case .wathen: "Wathen"
        case .nscaTable: "NSCA table"
        }
    }

    /// The formula, w = weight, r = repetitions.
    var formula: String {
        switch self {
        case .brzycki: "1RM = w × 36 ÷ (37 − r)"
        case .epley: "1RM = w × (1 + r ÷ 30)"
        case .lander: "1RM = 100 × w ÷ (101.3 − 2.67123 × r)"
        case .lombardi: "1RM = w × r^0.10"
        case .mayhew: "1RM = 100 × w ÷ (52.2 + 41.9 × e^(−0.055 × r))"
        case .oConner: "1RM = w × (1 + 0.025 × r)"
        case .wathen: "1RM = 100 × w ÷ (48.8 + 53.8 × e^(−0.075 × r))"
        case .nscaTable: "1RM = w ÷ table % for r"
        }
    }

    /// How the method works and how it differs from the others.
    var explanation: String {
        switch self {
        case .brzycki:
            "A straight line: every extra repetition takes 1/36 (about 2.8 %) of the max off the weight you can lift. Matt Brzycki published it to predict the max from repetitions to fatigue and meant it for up to 10 reps. Above that the estimates grow fast: at 20 reps the weight is only 47 % of the max. The app used only this formula before, so it is the default."
        case .epley:
            "Adds one thirtieth of the weight for every repetition. Boyd Epley, strength coach at the University of Nebraska, published it as a poundage chart, and it is one of the formulas online calculators use most. At 10 reps it gives exactly the same max as Brzycki, below 10 reps a slightly higher max, above 10 a lower one."
        case .lander:
            "Another straight line, almost the same as Brzycki: up to 10 reps the two differ by about one percentage point, Lander's max is slightly higher. Jeff Lander published it in the NSCA Journal. Like Brzycki it grows fast above 10 reps."
        case .lombardi:
            "A power curve: the weight times the reps to the power of 0.1. It flattens out, so every extra repetition adds less. For 2–3 reps it gives one of the highest estimates, for 10 reps and more the lowest of all methods (at 20 reps the weight is still 74 % of the max)."
        case .mayhew:
            "An exponential curve fitted to bench press sets to failure of college men and women. In the comparison by LeSuer et al. it was one of the two most accurate for the bench press. For 2–5 reps it gives the highest max of all methods (2 reps are taken as 90 % of the max), so a heavy double can look like a big jump."
        case .oConner:
            "Adds 2.5 % of the weight for every repetition, the gentlest straight line. From about 5 to 10 reps it gives the lowest or nearly the lowest estimates, so it is the cautious choice when your logged sets did not quite reach failure."
        case .wathen:
            "An exponential curve from the NSCA textbook Essentials of Strength Training and Conditioning. In the comparison by LeSuer et al. it was one of the two most accurate for the bench press and the most accurate for the squat. Its numbers are close to Epley's and stay sensible up to 20 reps."
        case .nscaTable:
            "Not a formula but the table of percentages and repetitions from the NSCA textbook: 2 reps 95 %, 5 reps 87 %, 8 reps 80 %, 10 reps 75 %, 12 reps 67 %, 15 reps 65 %. 13 and 14 reps are in a straight line between 12 and 15, more than 15 reps count as 15. The table coaches plan with, but it shows no spread between people."
        }
    }

    /// Where the method comes from.
    var sources: [LiteratureSource] {
        switch self {
        case .brzycki:
            [LiteratureSource(
                title: "Brzycki (1993)",
                citation: "Brzycki M. Strength testing – predicting a one-rep max from reps-to-fatigue. Journal of Physical Education, Recreation & Dance. 1993;64(1):88–90.",
                summary: "Introduces the formula as a safer way to test strength than lifting a true max: lift a lighter weight to fatigue and work the max out from the repetitions. Recommends sets of no more than 10 reps, because the prediction gets less accurate with more.")]
        case .epley:
            [LiteratureSource(
                title: "Epley (1985)",
                citation: "Epley B. Poundage chart. In: Boyd Epley Workout. Lincoln, NE: Body Enterprises; 1985.",
                summary: "A coaching chart from the University of Nebraska strength program listing the max for weights and repetitions. The formula behind it, weight × (1 + reps ÷ 30), spread through coaching practice rather than from a study.")]
        case .lander:
            [LiteratureSource(
                title: "Lander (1985)",
                citation: "Lander J. Maximums based on reps. National Strength and Conditioning Association Journal. 1985;6(6):60–61.",
                summary: "A short practical article with a table and a linear formula for the percentage of the max that can be lifted for a given number of reps. In percentages it is nearly identical to Brzycki.")]
        case .lombardi:
            [LiteratureSource(
                title: "Lombardi (1989)",
                citation: "Lombardi VP. Beginning Weight Training: The Safe and Effective Way. Dubuque, IA: W. C. Brown; 1989.",
                summary: "A weight training textbook for beginners. It gives the max as the weight times the repetitions to the power of 0.1.")]
        case .mayhew:
            [LiteratureSource(
                title: "Mayhew et al. (1992)",
                citation: "Mayhew JL, Ball TE, Arnold MD, Bowen JC. Relative muscular endurance performance as a predictor of bench press strength in college men and women. Journal of Applied Sport Science Research. 1992;6(4):200–206.",
                summary: "College men and women tested their bench press max and then lifted lighter loads to failure. The percentage of the max fell with the repetitions along an exponential curve, and one formula fitted to it is used for both. Made for the bench press.")]
        case .oConner:
            [LiteratureSource(
                title: "O'Conner et al. (1989)",
                citation: "O'Conner B, Simmons J, O'Shea P. Weight Training Today. St. Paul, MN: West Publishing; 1989.",
                summary: "A weight training textbook. Its linear formula adds 2.5 % of the weight per repetition, fewer than Epley's 3.3 %, so it gives lower estimates.")]
        case .wathen:
            [LiteratureSource(
                title: "Wathen (1994)",
                citation: "Wathen D. Load assignment. In: Baechle TR, ed. Essentials of Strength Training and Conditioning. Champaign, IL: Human Kinetics; 1994:435–446.",
                summary: "The chapter of the NSCA textbook on choosing training loads. It gives the exponential formula for the percentage of the max by repetitions, used to set loads from a set to failure.")]
        case .nscaTable:
            [LiteratureSource(
                title: "NSCA, Essentials (Baechle & Earle)",
                citation: "Baechle TR, Earle RW, eds. Essentials of Strength Training and Conditioning. 3rd ed. Champaign, IL: Human Kinetics; 2008. Table of %1RM and repetitions allowed.",
                summary: "The textbook of the National Strength and Conditioning Association, used for the CSCS certification. Its table of how many repetitions can be done at each percentage of the max is the usual starting point for planning training loads.")]
        }
    }
}

/// Studies that compare the methods, and approaches the app does not use.
enum OneRepMaxLiterature {
    /// Studies that test how accurate the estimates are.
    static let comparisons: [LiteratureSource] = [
        LiteratureSource(
            title: "LeSuer et al. (1997)",
            citation: "LeSuer DA, McCormick JH, Mayhew JL, Wasserstein RL, Arnold MD. The accuracy of prediction equations for estimating 1-RM performance in the bench press, squat, and deadlift. Journal of Strength and Conditioning Research. 1997;11(4):211–213.",
            summary: "67 untrained college students (40 men, 27 women) lifted their max and a set to failure in the bench press, squat and deadlift, and seven equations (Brzycki, Epley, Lander, Lombardi, Mayhew, O'Conner, Wathen) were compared. All of them followed the real max closely (r > 0.95), but not equally well: Mayhew and Wathen came closest in the bench press, Wathen in the squat, and every equation underestimated the deadlift. No single formula is best for every lift."),
        LiteratureSource(
            title: "Reynolds et al. (2006)",
            citation: "Reynolds JM, Gordon TJ, Robergs RA. Prediction of one repetition maximum strength from multiple repetition maximum testing and anthropometry. Journal of Strength and Conditioning Research. 2006;20(3):584–592.",
            summary: "70 people aged 18–69 lifted their 1, 5, 10 and 20 rep max in the chest press and the leg press. The 5 rep max predicted the real max best, 10 and 20 reps less well. The authors recommend estimating the max from no more than 10 reps. For the app: the estimate from your heavier sets is the one to trust."),
        LiteratureSource(
            title: "Nuzzo et al. (2024)",
            citation: "Nuzzo JL, Pinto MD, Nosaka K, Steele J. Maximal number of repetitions at percentages of the one repetition maximum: a meta-regression and moderator analysis of sex, age, training status, and exercise. Sports Medicine. 2024;54:303–321.",
            summary: "Pools 269 studies with 7289 people to update the table of repetitions at each percentage of the max. Sex, age and training status changed the relationship little, the exercise did, so the bench press and the leg press got their own tables. People differ a lot at the same percentage, which no table or formula shows: treat the recommended weights as a starting point.")
    ]

    /// Other ways to set loads. They need more than a weight and reps,
    /// so the app does not offer them.
    static let otherApproaches: [LiteratureSource] = [
        LiteratureSource(
            title: "Reps in reserve (RIR / RPE)",
            citation: "Zourdos MC, Klemp A, Dolan C, et al. Novel resistance training–specific rating of perceived exertion scale measuring repetitions in reserve. Journal of Strength and Conditioning Research. 2016;30(1):267–275.",
            summary: "Instead of going to failure you rate how many more reps you could have done (RPE 10 = none left, RPE 8 = two left) and adjust the load by it. It corrects the formulas for sets that stop short of failure, but needs one more number for every set."),
        LiteratureSource(
            title: "Bar speed (velocity based training)",
            citation: "González-Badillo JJ, Sánchez-Medina L. Movement velocity as a measure of loading intensity in resistance training. International Journal of Sports Medicine. 2010;31(5):347–352.",
            summary: "The bar moves slower the closer the load is to the max, almost in a straight line, so the speed of one lift tells the percentage of the max without going to failure. Needs a sensor or a camera to measure the speed.")
    ]
}
