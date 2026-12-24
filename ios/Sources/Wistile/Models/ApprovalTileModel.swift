import Foundation

/// Data model for `ApprovalTile` (pending confirmation / human-in-the-loop).
///
/// Actions are WidgetKit-safe deep links: pass `primaryURL` / `secondaryURL`
/// to render tappable `Link` pills, or leave them `nil` for visual-only
/// affordances. Developers who need interactive widgets can bind their own
/// `AppIntent` buttons around the tile body; the tile keeps the visual
/// treatment and slot budgets identical either way.
public struct ApprovalTileModel: Sendable, Equatable {
    public var eyebrow: String
    public var title: String
    /// Target metadata, e.g. recipient, amount, or repo (Small footnote).
    public var subtitle: String?
    /// Key impact detail (Medium one-liner).
    public var impactLabel: String?
    /// Preview quote/diff shown in the enclosed card on Large.
    public var preview: String?
    /// Optional queue chip, e.g. `"1 of 3"`.
    public var queueChip: String?
    public var primaryActionTitle: String
    public var secondaryActionTitle: String
    public var primaryURL: URL?
    public var secondaryURL: URL?
    public var updatedAt: Date?
    public var state: WistileTileState
    public var emptyMessage: String

    public init(
        eyebrow: String = "Approval",
        title: String,
        subtitle: String? = nil,
        impactLabel: String? = nil,
        preview: String? = nil,
        queueChip: String? = nil,
        primaryActionTitle: String = "Approve",
        secondaryActionTitle: String = "Dismiss",
        primaryURL: URL? = nil,
        secondaryURL: URL? = nil,
        updatedAt: Date? = nil,
        state: WistileTileState = .normal,
        emptyMessage: String = "No pending approvals"
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.impactLabel = impactLabel
        self.preview = preview
        self.queueChip = queueChip
        self.primaryActionTitle = primaryActionTitle
        self.secondaryActionTitle = secondaryActionTitle
        self.primaryURL = primaryURL
        self.secondaryURL = secondaryURL
        self.updatedAt = updatedAt
        self.state = state
        self.emptyMessage = emptyMessage
    }

    public var defaultStatusKind: WistileStatusKind { .pending }

    public var effectiveStatusKind: WistileStatusKind {
        state.isError ? .error : defaultStatusKind
    }

    /// Impact detail with sensible fallbacks for the Medium one-liner.
    public var resolvedImpactLabel: String? {
        impactLabel ?? subtitle ?? preview
    }

    /// Preview card text for Large, falling back to the impact/subtitle.
    public var resolvedPreview: String? {
        preview ?? impactLabel ?? subtitle
    }

    /// Action titles clamped to the size budget, primary first.
    public func resolvedActionTitles(for size: WistileWidgetSize) -> [String] {
        switch size.maxActions {
        case 0: return []
        case 1: return [primaryActionTitle]
        default: return [secondaryActionTitle, primaryActionTitle]
        }
    }

    public func footerLabel(now: Date = Date()) -> String? {
        if state.isStale {
            return WistileTimeLabel.staleLabel(updatedAt: updatedAt, now: now)
        }
        return WistileTimeLabel.updatedLabel(updatedAt: updatedAt, now: now)
    }

    public func isStale(now: Date = Date(), threshold: TimeInterval) -> Bool {
        WistileTimeLabel.isStale(state: state, updatedAt: updatedAt, threshold: threshold, now: now)
    }
}
