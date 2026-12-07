//
//  PracticeReviewReporter.swift
//  VerseByVerse
//

import Foundation

/// One anonymous practice review, in the shape `POST /stats/reviews` takes:
/// one per verse reviewed when a session completes.
///
/// It holds nothing that identifies a person or a device: `cardId` is a random
/// id for the verse (``Verse/statsCardID``), and there is no user, install,
/// session or location data. Verse text is never included. **Don't add fields
/// that could identify someone**, and keep the API's table in step.
nonisolated struct PracticeReviewReport: Codable, Equatable, Sendable {
    var cardId: UUID
    var reviewedAt: Date
    /// 1 = Again … 4 = Easy.
    var rating: Int
    /// 0…1.
    var score: Double
    /// Verbal Recite counted toward the score.
    var recited: Bool
    var translation: String
    var book: String
    var chapter: Int
    var verse: Int
    var passageVerseCount: Int
    var verseWordCount: Int
    /// A count only: never which words.
    var missedWordCount: Int
    var sessionSeconds: Int
    var appVersion: String

    /// The longest session the API accepts; longer ones are clamped.
    static let maxSessionSeconds = 7200
}

/// Sends anonymous practice reviews to the API. Fire-and-forget like
/// ``FUMSReporter``: it can never fail or delay the UI, and a review that
/// can't be sent is simply dropped (nothing is queued or retried across
/// launches). Retrying a send is safe: the API ignores a repeat.
final class PracticeReviewReporter: Sendable {
    static let shared = PracticeReviewReporter(send: sendReviews)

    private static let log = AppLog.category("PracticeReviewReporter")
    private let send: @Sendable ([PracticeReviewReport]) async -> Void

    /// - Parameter send: Performs the request. Injectable so tests can observe
    ///   what would be sent without touching the network.
    init(send: @escaping @Sendable ([PracticeReviewReport]) async -> Void) {
        self.send = send
    }

    /// Sends one batch and returns immediately. Callers ignore the result; the
    /// returned task exists so tests can wait for the send. Returns `nil` when
    /// there is nothing to report.
    @discardableResult
    func report(_ reviews: [PracticeReviewReport]) -> Task<Void, Never>? {
        guard !reviews.isEmpty else { return nil }
        return Task { [send] in await send(reviews) }
    }

    /// The request body: snake_case keys and ISO-8601 dates, as the API expects.
    static func body(for reviews: [PracticeReviewReport]) throws -> Data {
        struct Batch: Encodable {
            let reviews: [PracticeReviewReport]
        }
        let encoder = JSONEncoder.vbv
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return try encoder.encode(Batch(reviews: reviews))
    }

    /// The real send. The request carries the App Attest token when there is
    /// one (the server requires it where it enforces attestation), retries once
    /// after an expired token, and logs only the outcome. Never log the token.
    @Sendable
    private static func sendReviews(_ reviews: [PracticeReviewReport]) async {
        do {
            let body = try body(for: reviews)
            var status = try await post(body)
            if status == 401 {
                // The token expired or was rejected; `post` will fetch a fresh one.
                AppAttestClient.shared.invalidateToken()
                status = try await post(body)
            }
            log.info("Practice reviews -> HTTP \(status) (\(reviews.count) review(s))")
        } catch {
            log.info("Practice reviews not sent (\(reviews.count)): \(error.localizedDescription)")
        }
    }

    private static func post(_ body: Data) async throws -> Int {
        var request = URLRequest(url: AppFunctions.apiBaseURL.appendingPathComponent("stats/reviews"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        if let token = await AppAttestClient.shared.token() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let (_, response) = try await NetworkClient.shared.raw(request)
        return response.statusCode
    }
}
