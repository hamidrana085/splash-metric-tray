import Cocoa

/// Builds the small native popover shown when an indicator is clicked.
/// Each popover shows the indicator's value plus an honest explanation of
/// what the value means or, when unavailable, why it reads "N/A".
enum PopoverBuilder {

    static func content(for indicator: Indicator, status: SplashStatus, derived: DerivedRates) -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 150))

        let title = NSTextField(labelWithString: titleText(for: indicator))
        title.font = .boldSystemFont(ofSize: 13)

        let value = NSTextField(labelWithString: valueText(for: indicator, status: status, derived: derived))
        value.font = .monospacedSystemFont(ofSize: 24, weight: .semibold)
        value.textColor = valueColor(for: indicator, status: status)

        let caption = NSTextField(wrappingLabelWithString: captionText(for: indicator, status: status, derived: derived))
        caption.font = .systemFont(ofSize: 11)
        caption.textColor = .secondaryLabelColor
        caption.maximumNumberOfLines = 4

        let stack = NSStackView(views: [title, value, caption])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)

        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: 260),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -12),
        ])
        return container
    }

    // MARK: Titles

    private static func titleText(for indicator: Indicator) -> String {
        switch indicator {
        case .generation: return "Generation speed"
        case .reading:    return "Reading speed"
        case .activity:   return "Request tokens"
        case .context:    return "Context usage"
        }
    }

    // MARK: Values

    private static func valueText(for indicator: Indicator, status: SplashStatus, derived: DerivedRates) -> String {
        guard status.ready == true else { return "N/A" }
        switch indicator {
        case .generation:
            if status.activeRequests.isEmpty { return "idle" }
            return derived.generation != nil
                ? String(format: "%.1f t/s", derived.generation!)
                : "N/A"
        case .reading:
            if !status.anyPrefilling { return "idle" }
            return derived.reading != nil
                ? String(format: "%.1f t/s", derived.reading!)
                : "N/A"
        case .activity:
            let waiting = status.admissionWaiting ?? 0
            return "\(status.activeRequests.count) active · \(waiting) waiting"
        case .context:
            guard let max = status.maximumContextTokens else { return "N/A" }
            let used = status.promptTokensUsed ?? 0
            return "\(used) / \(max)"
        }
    }

    private static func valueColor(for indicator: Indicator, status: SplashStatus) -> NSColor {
        guard status.ready == true else { return .secondaryLabelColor }
        switch indicator {
        case .generation: return status.activeRequests.isEmpty ? .secondaryLabelColor : .systemGreen
        case .reading:    return status.anyPrefilling ? .systemTeal : .secondaryLabelColor
        default:          return .labelColor
        }
    }

    // MARK: Captions

    private static func captionText(for indicator: Indicator, status: SplashStatus, derived: DerivedRates) -> String {
        if status.ready != true {
            return "Splash is not reachable or not ready. Value shown as N/A."
        }
        switch indicator {
        case .generation:
            return status.activeRequests.isEmpty
                ? "No request is generating right now."
                : "Per-request output rate from generated_tokens deltas over elapsed time."
        case .reading:
            return status.anyPrefilling
                ? "Prompt ingestion rate while the prompt is being read."
                : "No request is currently reading a prompt."
        case .activity:
            if status.currentRequestTokens == nil {
                return "No request is active yet. Generated answer tokens appear when one starts."
            }
            return "Generated answer tokens for the current request."
        case .context:
            return "Prompt tokens against the server's maximum context window."
        }
    }
}

/// Rates derived by the monitor, passed to the popover so it can show N/A when a
/// per-request value is not available.
struct DerivedRates {
    var generation: Double?
    var reading: Double?
}
