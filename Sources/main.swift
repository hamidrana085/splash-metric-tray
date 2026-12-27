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
    case activity     // generated answer tokens for the current request
    case context     // context window usage
}

// MARK: - App delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = SplashMonitor()
    private var pollTimer: Timer?

    // A single unified tray icon. Clicking it opens one popover that lists
    // all three indicators together, each as its own row.
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.imagePosition = .imageOnly
        item.button?.target = self
        item.button?.action = #selector(trayClicked(_:))
        statusItem = item

        monitor.start()
        refreshUI()

        // 1-second refresh loop.
        pollTimer = Timer.scheduledTimer(withTimeInterval: SplashMonitor.pollInterval, repeats: true) { [weak self] _ in
            self?.monitor.poll()
            self?.refreshUI()
        }
    }

    @objc private func trayClicked(_ sender: NSStatusBarButton) {
        let popover = popover ?? NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = PopoverViewController(content: PopoverBuilder.unifiedContent(
            status: monitor.latest, derived: derivedRates()))
        if popover.isShown {
            popover.close()
        } else {
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
        }
        self.popover = popover
    }

    private func refreshUI() {
        statusItem?.button?.image = trayImage(monitor.latest)
    }

    private func derivedRates() -> DerivedRates {
        DerivedRates(generation: monitor.derivedGenerationRate)
    }

    /// Renders the single tray image shown in the menu bar: each indicator's
    /// icon and live value side by side, separated by a divider. The whole line is
    /// drawn as one attributed string, then recolored with a labelColor fill using
    /// .sourceAtop so the icons render white to match the text.
    private func trayImage(_ s: SplashStatus) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)

        func icon(_ symbol: String) -> NSAttributedString {
            let attachment = NSTextAttachment()
            attachment.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            return NSAttributedString(attachment: attachment)
        }

        let line = NSMutableAttributedString()
        line.append(icon("bolt.fill"))
        line.append(NSAttributedString(string: " " + generationText(s)))
        line.append(NSAttributedString(string: "   |   "))
        line.append(icon("number"))
        line.append(NSAttributedString(string: " " + activityText(s)))
        line.append(NSAttributedString(string: "   |   "))
        line.append(icon("memorychip"))
        line.append(NSAttributedString(string: " " + contextText(s)))
        line.addAttributes([.font: font], range: NSRange(location: 0, length: line.length))

        let size = line.size()
        let image = NSImage(size: NSSize(width: ceil(size.width), height: ceil(size.height)))
        image.lockFocus()
        line.draw(at: .zero)

        // Recolor the drawn glyphs (including the icons) to labelColor so they
        // render white in the menu bar instead of black.
        NSGraphicsContext.current?.compositingOperation = .sourceAtop
        NSColor.labelColor.setFill()
        NSRect(origin: .zero, size: image.size).fill()

        image.unlockFocus()
        return image
    }
}

// MARK: - Indicator text (N/A when data is unavailable)

extension AppDelegate {
    private func generationText(_ s: SplashStatus) -> String {
        guard s.ready == true else { return "N/A" }
        return s.activeRequests.isEmpty ? "idle" : rateText(s, derived.generation)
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
    private var derived: DerivedRates { DerivedRates(generation: monitor.derivedGenerationRate) }
}

// MARK: - Popover view controller wrapper

final class PopoverViewController: NSViewController {
    private let content: NSView
    init(content: NSView) { self.content = content; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func loadView() { view = content }
}
