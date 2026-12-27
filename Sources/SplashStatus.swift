import Foundation

/// A single entry from Splash's `active_requests` array. Field names match the
/// live `/status` schema (schema_version 9). Anything we cannot map is left nil
/// so the UI can show "N/A" instead of guessing.
struct ActiveRequest: Equatable {
    var id: Int
    var phase: String            // "prefill" | "decode"
    var promptTokens: Int?       // total prompt tokens for this request
    var promptProcessed: Int?      // tokens ingested so far
    var generatedTokens: Int?        // output tokens produced so far
    var maxNewTokens: Int?
    var ageMs: Double?

    static func parse(_ obj: [String: Any]) -> ActiveRequest? {
        guard let id = obj["id"] as? Int else { return nil }
        return ActiveRequest(
            id: id,
            phase: obj["phase"] as? String ?? "unknown",
            promptTokens: obj["prompt_tokens"] as? Int,
            promptProcessed: obj["prompt_processed"] as? Int,
            generatedTokens: obj["generated_tokens"] as? Int,
            maxNewTokens: obj["max_new_tokens"] as? Int,
            ageMs: obj["age_ms"] as? Double)
    }
}

/// Parsed subset of the Splash `GET /status` response. No machine specs, model
/// names, or context limits are hardcoded; everything comes from the server.
/// Fields the server omits are nil and rendered as "N/A" by the UI.
struct SplashStatus {
    var ready: Bool?
    var maximumContextTokens: Int?          // top-level context ceiling
    var activeRequests: [ActiveRequest] = []
    var admissionWaiting: Int?
    var generationTokensPerSecond: Double?  // metrics.decode_tokens_per_second (aggregate)
    var prefillTokensPerSecond: Double?    // metrics.prefill_tokens_per_second (aggregate)
    var httpActive: Int?

    static func parse(_ data: Data) -> SplashStatus {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return SplashStatus()
        }
        var s = SplashStatus()
        s.ready = root["ready"] as? Bool
        s.maximumContextTokens = root["maximum_context_tokens"] as? Int
        if let admission = root["admission"] as? [String: Any] {
            s.admissionWaiting = admission["waiting"] as? Int
        }
        if let metrics = root["metrics"] as? [String: Any] {
            s.generationTokensPerSecond = metrics["decode_tokens_per_second"] as? Double
            s.prefillTokensPerSecond = metrics["prefill_tokens_per_second"] as? Double
        }
        s.httpActive = (root["http"] as? [String: Any])?["active"] as? Int
        if let reqs = root["active_requests"] as? [[String: Any]] {
            s.activeRequests = reqs.compactMap(ActiveRequest.parse)
        }
        return s
    }

    var anyPrefilling: Bool { activeRequests.contains { $0.phase == "prefill" } }
    var anyDecoding: Bool { activeRequests.contains { $0.phase == "decode" } }

    /// Generated answer tokens for a single request (not the context total).
    /// Nil when no request is active.
    var currentRequestTokens: Int? {
        guard let req = activeRequests.first else { return nil }
        return req.generatedTokens
    }

    /// Prompt tokens currently occupying context, taken from the active request
    /// that reports the most. Nil when no request is active or the field is absent,
    /// so the UI can show "N/A" instead of guessing.
    var promptTokensUsed: Int? {
        activeRequests.compactMap { $0.promptTokens }.max()
    }
}
