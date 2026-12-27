import Foundation

/// Polls Splash `/status` once per second over a reusable session.
///
/// Derives the four indicators from real server data only. Per-request generation
/// speed comes from `generated_tokens` deltas over elapsed time (not the aggregate
/// `decode_tokens_per_second`, which the docs label as not a single request's rate).
/// Reading speed comes from `prompt_processed` progress samples. When a value cannot
/// be obtained it is nil and the UI shows "N/A" with a reason. No inference is
/// issued by this app; nothing here launches or restarts Splash.
final class SplashMonitor {
    static let baseURL = URL(string: "http://127.0.0.1:8000")!
    static let pollInterval: TimeInterval = 1.0

    private(set) var latest = SplashStatus()
    private var lastPoll: Date?

    // Per-request previous samples so we can derive rates from deltas.
    private var previousGenerated: [Int: Int] = [:]
    private var previousProcessed: [Int: Int] = [:]

    // Derived, per-second rates for the currently active request (nil if none).
    private(set) var derivedGenerationRate: Double?
    private(set) var derivedReadingRate: Double?

    /// Last recorded prompt-token usage while a request was active, so the context
    /// indicator keeps showing the final value instead of snapping back to zero when idle.
    private(set) var lastRecordedContextUsage: Int?

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        config.httpAdditionalHeaders = ["Accept": "application/json"]
        session = URLSession(configuration: config)
    }

    func start() { poll() }

    func poll() {
        var request = URLRequest(url: Self.baseURL.appending(path: "status"))
        request.timeoutInterval = 2.5
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let task = session.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            DispatchQueue.main.async {
                if let http = response as? HTTPURLResponse, http.statusCode == 200, let data {
                    self.latest = SplashStatus.parse(data)
                    self.updateDerivedRates()
                    // Remember the last recorded context usage so it persists after a request ends.
                    if !self.latest.activeRequests.isEmpty, let used = self.latest.promptTokensUsed {
                        self.lastRecordedContextUsage = used
                    }
                } else {
                    // Server unreachable / non-200: indicators show N/A.
                    self.latest = SplashStatus()
                    self.derivedGenerationRate = nil
                    self.derivedReadingRate = nil
                }
                self.lastPoll = Date()
            }
        }
        task.resume()
    }

    /// Derives per-request rates from progress samples taken across polls.
    private func updateDerivedRates() {
        let now = Date()
        guard let prev = lastPoll else { return }
        let dt = now.timeIntervalSince(prev)
        guard dt > 0 else { return }

        // Generation speed: only meaningful while a request is decoding.
        if let req = latest.activeRequests.first(where: { $0.phase == "decode" }),
           let gen = req.generatedTokens, let prevGen = previousGenerated[req.id] {
            derivedGenerationRate = Double(gen - prevGen) / dt
        } else {
            derivedGenerationRate = nil
        }

        // Reading speed: prompt ingestion rate while a request is prefilling.
        if let req = latest.activeRequests.first(where: { $0.phase == "prefill" }),
           let processed = req.promptProcessed, let prevProcessed = previousProcessed[req.id] {
            derivedReadingRate = Double(processed - prevProcessed) / dt
        } else {
            derivedReadingRate = nil
        }

        // Remember samples for the next poll.
        var nextGen: [Int: Int] = [:]
        var nextProcessed: [Int: Int] = [:]
        for req in latest.activeRequests {
            if let g = req.generatedTokens { nextGen[req.id] = g }
            if let p = req.promptProcessed { nextProcessed[req.id] = p }
        }
        previousGenerated = nextGen
        previousProcessed = nextProcessed
    }
}
