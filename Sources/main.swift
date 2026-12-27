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

/// Rates derived by the monitor, used so a per-request value can read N/A
/// when it is not available.
struct DerivedRates {
    var generation: Double?
}

// MARK: - App delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = SplashMonitor()
    private var pollTimer: Timer?

    // A single unified tray icon. Clicking it opens a standard NSMenu
    // (no custom views, no bounce animation — native macOS dropdown look).
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.imagePosition = .imageOnly
        item.button?.target = self
        item.button?.action = #selector(trayClicked(_:))
        statusItem = item

        // Native menu: "Open Splash" above "Quit".
        let menu = NSMenu()
        let openSplashItem = NSMenuItem(title: "Open Splash", action: #selector(openSplashApp), keyEquivalent: "")
        openSplashItem.target = self
        menu.addItem(openSplashItem)
        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        item.menu = menu

        monitor.start()
        refreshUI()

        // 1-second refresh loop.
        pollTimer = Timer.scheduledTimer(withTimeInterval: SplashMonitor.pollInterval, repeats: true) { [weak self] _ in
            self?.monitor.poll()
            self?.refreshUI()
        }
    }

    @objc private func trayClicked(_ sender: NSStatusBarButton) {
        // The item's menu handles display; nothing extra to do here.
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    @objc private func openSplashApp() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications/Splash.app"))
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
        line.append(NSAttributedString(string: "   "))
        line.append(icon("number"))
        line.append(NSAttributedString(string: " " + activityText(s)))
        line.append(NSAttributedString(string: "   "))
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
        return "\(tokens) tk"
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

