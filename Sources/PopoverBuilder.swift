import Cocoa

/// Builds the small native popover shown when an indicator is clicked.
/// Each popover shows the indicator's value plus an honest explanation of
/// what the value means or, when unavailable, why it reads "N/A".
enum PopoverBuilder {

    /// The unified popover content: one list with all three indicators together.
    static func unifiedContent(status: SplashStatus, derived: DerivedRates) -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 190))

        let title = NSTextField(labelWithString: "Splash")
        title.font = .boldSystemFont(ofSize: 14)

        let rows = NSStackView(views: [
            row(symbol: "bolt.fill", label: "Generation", value: generationRow(status, derived: derived)),
            row(symbol: "number", label: "Request tokens", value: activityRow(status)),
            row(symbol: "memorychip", label: "Context", value: contextRow(status)),
        ])
        rows.orientation = .vertical
        rows.alignment = .leading
        rows.spacing = 10

        let caption = NSTextField(wrappingLabelWithString:
            "Live values from Splash. Values read N/A when the server is unreachable.")
        caption.font = .systemFont(ofSize: 10)
        caption.textColor = .secondaryLabelColor
        caption.maximumNumberOfLines = 3

        let column = NSStackView(views: [title, rows, caption])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 10
        column.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(column)

        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: 260),
            column.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            column.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
            column.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            column.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -12),
        ])
        return container
    }

    /// One list row: icon + label on the left, value on the right.
    private static func row(symbol: String, label: String, value: String) -> NSView {
        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 14).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 14).isActive = true

        let labelField = NSTextField(labelWithString: label)
        labelField.font = .systemFont(ofSize: 12)

        let valueField = NSTextField(labelWithString: value)
        valueField.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        valueField.textColor = .secondaryLabelColor

        let row = NSStackView(views: [icon, labelField])
        row.orientation = .horizontal
        row.spacing = 6
        row.distribution = .fill

        let spacer = NSView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.widthAnchor.constraint(greaterThanOrEqualToConstant: 24).isActive = true

        let row2 = NSStackView(views: [row, spacer, valueField])
        row2.orientation = .horizontal
        row2.alignment = .lastBaseline

        return row2
    }

    private static func generationRow(_ s: SplashStatus, derived: DerivedRates) -> String {
        guard s.ready == true else { return "N/A" }
        if s.activeRequests.isEmpty { return "idle" }
        guard let rate = derived.generation else { return "N/A" }
        return String(format: "%.1f t/s", rate)
    }
    private static func activityRow(_ s: SplashStatus) -> String {
        guard s.ready == true else { return "N/A" }
        return s.currentRequestTokens.map { "\($0) tok" } ?? "idle"
    }
    private static func contextRow(_ s: SplashStatus) -> String {
        guard s.ready == true, let max = s.maximumContextTokens else { return "N/A" }
        let used = s.promptTokensUsed ?? 0
        return "\(Int(Double(used) / Double(max) * 100))% ctx"
    }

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
}
