import Foundation

/// Data model for `SummaryTile` (AI summary / brief).
public struct SummaryTileModel: Sendable, Equatable {
    public var eyebrow: String
    public var title: String
    /// One-line takeaway used by Small (and as fallback highlight text).
    public var takeaway: String?
    /// Structured bullets; clamped per size (Medium 2, Large 4, Small none).
    public var items: [String]
    /// Optional enclosed takeaway block shown on Large.
    public var highlight: String?
    /// Optional header count chip (Medium/Large), e.g. `"4 updates"`.
    public var countChip: String?
    /// Optional source-count footer suffix for Large, e.g. `"3 sources"`.
    public var sourceCountLabel: String?
    public var updatedAt: Date?
    public var state: WistileTileState
    /// Message shown in the empty state.
    public var emptyMessage: String

    public init(
        eyebrow: String = "Summary",
        title: String,
        takeaway: String? = nil,
        items: [String] = [],
        highlight: String? = nil,
        countChip: String? = nil,
        sourceCountLabel: String? = nil,
        updatedAt: Date? = nil,
        state: WistileTileState = .normal,
        emptyMessage: String = "All caught up"
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.takeaway = takeaway
        self.items = items
        self.highlight = highlight
        self.countChip = countChip
        self.sourceCountLabel = sourceCountLabel
        self.updatedAt = updatedAt
        self.state = state
        self.emptyMessage = emptyMessage
    }

    public var defaultStatusKind: WistileStatusKind { .summary }

    /// Error state switches the dot to `status.error`; otherwise the tile's
    /// default semantic kind is used.
    public var effectiveStatusKind: WistileStatusKind {
        state.isError ? .error : defaultStatusKind
    }

    public func resolvedItems(for size: WistileWidgetSize) -> [String] {
        size.clampedItems(items)
    }

    /// Small body copy: the takeaway, falling back to the first item.
    public var smallBodyText: String? {
        takeaway ?? items.first
    }

    public func footerLabel(now: Date = Date()) -> String? {
        if state.isStale {
            return WistileTimeLabel.staleLabel(updatedAt: updatedAt, now: now)
        }
        return WistileTimeLabel.updatedLabel(updatedAt: updatedAt, now: now)
    }

    /// Large footer: timestamp plus optional source count.
    public func largeFooterLabel(now: Date = Date()) -> String? {
        var parts: [String] = []
        if let footer = footerLabel(now: now) { parts.append(footer) }
        if let sourceCountLabel { parts.append(sourceCountLabel) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    public func isStale(now: Date = Date(), threshold: TimeInterval) -> Bool {
        WistileTimeLabel.isStale(state: state, updatedAt: updatedAt, threshold: threshold, now: now)
    }
}
