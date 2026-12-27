import Cocoa

// MARK: - Entry point (top-level code for a bundled binary)

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only: no Dock icon, no app-switcher entry
app.run()

// MARK: - Indicator identity

enum Indicator: CaseIterable {
    case generation   // output tokens / second
    case reading     // prompt ingestion / second (prefill)
    case activity     // requests being served, queued, waiting
    case context     // context window usage
}

// MARK: - App delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = SplashMonitor()
    private var pollTimer: Timer?

    // One clickable status item per indicator, ordered left to right.
    private var items: [Indicator: NSStatusItem] = [:]
    private var popovers: [Indicator: NSPopover] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        for indicator in Indicator.allCases {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.button?.target = self
            item.button?.action = #selector(indicatorClicked(_:))
            items[indicator] = item
        }

        monitor.start()
        refreshUI()

        // 1-second refresh loop.
        pollTimer = Timer.scheduledTimer(withTimeInterval: SplashMonitor.pollInterval, repeats: true) { [weak self] _ in
            self?.monitor.poll()
            self?.refreshUI()
        }
    }

    @objc private func indicatorClicked(_ sender: NSStatusBarButton) {
        guard let indicator = items.first(where: { $0.value.button === sender })?.key else { return }
        showPopover(for: indicator)
    }

    private func showPopover(for indicator: Indicator) {
        guard let button = items[indicator]?.button else { return }
        let popover = popovers[indicator] ?? NSPopover()
        popovers[indicator] = popover
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = makePopoverController(for: indicator)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    private func makePopoverController(for indicator: Indicator) -> NSViewController {
        let vc = NSViewController()
        let content = PopoverBuilder.content(for: indicator, status: monitor.latest, derived: derivedRates())
        vc.view = content
        return vc
    }

    private func derivedRates() -> DerivedRates {
        DerivedRates(generation: monitor.derivedGenerationRate, reading: monitor.derivedReadingRate)
    }

    private func refreshUI() {
        let s = monitor.latest
        set(items[.generation]!, symbol: "bolt.fill", text: generationText(s))
        set(items[.reading]!, symbol: "doc.text", text: readingText(s))
        set(items[.activity]!, symbol: "chart.bar", text: activityText(s))
        set(items[.context]!, symbol: "memorychip", text: contextText(s))
    }

    private func set(_ item: NSStatusItem, symbol: String, text: String) {
        item.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        item.button?.imagePosition = .imageLeading
        item.button?.attributedTitle = NSAttributedString(string: text)
    }
}

// MARK: - Indicator text (N/A when data is unavailable)

extension AppDelegate {
    private func generationText(_ s: SplashStatus) -> String {
        guard s.ready == true else { return "N/A" }
        return s.activeRequests.isEmpty ? "idle" : rateText(s, derived.generation)
    }
    private func readingText(_ s: SplashStatus) -> String {
        guard s.ready == true else { return "N/A" }
        return s.anyPrefilling ? rateText(s, derived.reading) : "idle"
    }
    private func activityText(_ s: SplashStatus) -> String {
        guard s.ready == true else { return "N/A" }
        guard let tokens = s.currentRequestTokens else { return "idle" }
        return "\(tokens) tok"
    }
    private func contextText(_ s: SplashStatus) -> String {
        guard s.ready == true, let max = s.maximumContextTokens else { return "N/A" }
        // When idle, show the last recorded usage instead of snapping back to 0.
        let used = s.promptTokensUsed ?? monitor.lastRecordedContextUsage ?? 0
        return "\(Int(Double(used) / Double(max) * 100))% ctx"
    }
    private func rateText(_ s: SplashStatus, _ rate: Double?) -> String {
        rate.map { String(format: "%.0f t/s", $0) } ?? "N/A"
    }
    private var derived: DerivedRates { DerivedRates(generation: monitor.derivedGenerationRate, reading: monitor.derivedReadingRate) }
}
