import Foundation

/// Data model for `ResultTile` (generated result / output preview).
///
/// `primaryURL` / `secondaryURL` render WidgetKit-safe `Link` pills when
/// present; when `nil`, the actions render as visual affordances only.
public struct ResultTileModel: Sendable, Equatable {
    public var eyebrow: String
    public var title: String
    /// Preview text (excerpt or formatted snippet) shown in body slots.
    public var preview: String?
    /// Optional artifact-type chip, e.g. `"Draft"`, `"Code"`, `"Image"`.
    public var artifactTypeChip: String?
    public var primaryActionTitle: String
    public var secondaryActionTitle: String?
    public var primaryURL: URL?
    public var secondaryURL: URL?
    public var updatedAt: Date?
    public var state: WistileTileState
    public var emptyMessage: String

    public init(
        eyebrow: String = "Result",
        title: String,
        preview: String? = nil,
        artifactTypeChip: String? = nil,
        primaryActionTitle: String = "Open",
        secondaryActionTitle: String? = "Copy",
        primaryURL: URL? = nil,
        secondaryURL: URL? = nil,
        updatedAt: Date? = nil,
        state: WistileTileState = .normal,
        emptyMessage: String = "Nothing here yet"
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.preview = preview
        self.artifactTypeChip = artifactTypeChip
        self.primaryActionTitle = primaryActionTitle
        self.secondaryActionTitle = secondaryActionTitle
        self.primaryURL = primaryURL
        self.secondaryURL = secondaryURL
        self.updatedAt = updatedAt
        self.state = state
        self.emptyMessage = emptyMessage
    }

    public var defaultStatusKind: WistileStatusKind { .success }

    public var effectiveStatusKind: WistileStatusKind {
        state.isError ? .error : defaultStatusKind
    }

    /// Action titles clamped to the size budget (secondary first).
    public func resolvedActionTitles(for size: WistileWidgetSize) -> [String] {
        switch size.maxActions {
        case 0: return []
        case 1: return [primaryActionTitle]
        default:
            if let secondaryActionTitle { return [secondaryActionTitle, primaryActionTitle] }
            return [primaryActionTitle]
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
