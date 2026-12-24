import Foundation

/// State of one step in a `TaskProgressTile` checklist.
public enum WistileStepState: String, Sendable, Equatable, CaseIterable {
    case done
    case active
    case pending
}

/// One checklist step for `TaskProgressTile` (Large).
public struct WistileTaskStep: Sendable, Equatable {
    public var title: String
    public var state: WistileStepState

    public init(title: String, state: WistileStepState) {
        self.title = title
        self.state = state
    }
}

/// Data model for `TaskProgressTile` (in-progress AI task).
public struct TaskProgressTileModel: Sendable, Equatable {
    public var eyebrow: String
    public var title: String
    /// Current step shown on Small/Medium and as the Large footer sub-status.
    public var currentStepTitle: String?
    /// Checklist steps (Large renders at most 5).
    public var steps: [WistileTaskStep]
    /// Overall progress in `0...1`; clamped on assignment/initialization.
    public var progress: Double {
        didSet { progress = min(1, max(0, progress)) }
    }
    /// Optional header chip on Large (defaults to `"Running"` in the view).
    public var statusChip: String?
    /// Optional ETA hint, e.g. `"~2 min left"` (Small footer / Medium footer).
    public var etaLabel: String?
    /// Optional elapsed hint, e.g. `"3m elapsed"` (Large footer).
    public var elapsedLabel: String?
    public var updatedAt: Date?
    public var state: WistileTileState
    public var emptyMessage: String

    public init(
        eyebrow: String = "Task",
        title: String,
        currentStepTitle: String? = nil,
        steps: [WistileTaskStep] = [],
        progress: Double,
        statusChip: String? = nil,
        etaLabel: String? = nil,
        elapsedLabel: String? = nil,
        updatedAt: Date? = nil,
        state: WistileTileState = .normal,
        emptyMessage: String = "No tasks in progress"
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.currentStepTitle = currentStepTitle
        self.steps = steps
        self.progress = min(1, max(0, progress))
        self.statusChip = statusChip
        self.etaLabel = etaLabel
        self.elapsedLabel = elapsedLabel
        self.updatedAt = updatedAt
        self.state = state
        self.emptyMessage = emptyMessage
    }

    public var defaultStatusKind: WistileStatusKind { .running }

    public var effectiveStatusKind: WistileStatusKind {
        state.isError ? .error : defaultStatusKind
    }

    /// Whole-percent value, e.g. `68` for `0.68`.
    public var percentValue: Int {
        Int((progress * 100).rounded())
    }

    /// Tabular-friendly percent label, e.g. `"68%"`.
    public var percentLabel: String { "\(percentValue)%" }

    /// 1-based number of the current step. The first active step wins;
    /// otherwise the count of completed steps (so all-done reports the last
    /// step), clamped into `1...steps.count`.
    public var currentStepNumber: Int? {
        guard !steps.isEmpty else { return nil }
        if let activeIndex = steps.firstIndex(where: { $0.state == .active }) {
            return activeIndex + 1
        }
        let doneCount = steps.filter { $0.state == .done }.count
        return min(max(doneCount, 1), steps.count)
    }

    public var currentStep: WistileTaskStep? {
        if let title = currentStepTitle {
            return WistileTaskStep(title: title, state: .active)
        }
        guard let number = currentStepNumber else { return nil }
        return steps[number - 1]
    }

    /// `"Step 3 of 5"` when steps exist, else `nil`.
    public var stepRatioLabel: String? {
        guard let number = currentStepNumber else { return nil }
        return "Step \(number) of \(steps.count)"
    }

    /// Compact `"3/5"` ratio for chips/footers, else `nil`.
    public var compactStepLabel: String? {
        guard let number = currentStepNumber else { return nil }
        return "\(number)/\(steps.count)"
    }

    /// Steps clamped to the Large checklist budget (5).
    public var resolvedSteps: [WistileTaskStep] {
        Array(steps.prefix(5))
    }

    public func footerLabel(now: Date = Date()) -> String? {
        if state.isStale {
            return WistileTimeLabel.staleLabel(updatedAt: updatedAt, now: now)
        }
        return WistileTimeLabel.updatedLabel(updatedAt: updatedAt, now: now)
    }

    /// Medium footer: step ratio plus ETA.
    public func mediumFooterLabel(now: Date = Date()) -> String? {
        var parts: [String] = []
        if let stepRatioLabel { parts.append(stepRatioLabel) }
        if let etaLabel { parts.append(etaLabel) }
        if parts.isEmpty { return footerLabel(now: now) }
        return parts.joined(separator: " · ")
    }

    /// Large footer: elapsed time plus current sub-status.
    public func largeFooterLabel(now: Date = Date()) -> String? {
        var parts: [String] = []
        if let elapsedLabel { parts.append(elapsedLabel) }
        if let current = currentStep?.title { parts.append(current) }
        if parts.isEmpty { return footerLabel(now: now) }
        return parts.joined(separator: " · ")
    }

    /// Small footer: ETA or elapsed time when provided, else the timestamp.
    public func smallFooterLabel(now: Date = Date()) -> String? {
        etaLabel ?? elapsedLabel ?? footerLabel(now: now)
    }

    public func isStale(now: Date = Date(), threshold: TimeInterval) -> Bool {
        WistileTimeLabel.isStale(state: state, updatedAt: updatedAt, threshold: threshold, now: now)
    }
}
