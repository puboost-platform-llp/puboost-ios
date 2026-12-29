import Foundation
import Segment

/// Everything that exists once the app has started Puboost.
final class Running {
    let analytics: Analytics
    private let identifyURL: URL
    private let memory: UserDefaults
    private let queue = DispatchQueue(label: "com.puboost.identify", qos: .utility)

    /// Moves on at each sign-out, so an answer about the last person is never used for the next. Read only on `queue`.
    private var turn = 0

    init(key: AppKey, identifyURL: URL, options: PuboostOptions) {
        self.identifyURL = identifyURL
        memory = UserDefaults(suiteName: "com.puboost") ?? .standard
        // The library underneath reports on itself to its maker unless told not to.
        Telemetry.shared.enable = false
        let host = "\(options.eventsHost)/v1"
        let configuration = Configuration(writeKey: key.writeKey)
            .apiHost(host)
            .cdnHost(host)
            .setTrackedApplicationLifecycleEvents(options.lifecycleEvents ? .all : .none)
            .requestFactory { request in
                // The visitor's address is never kept.
                var asked = request
                asked.setValue("remove", forHTTPHeaderField: "X-IP-Policy")
                return asked
            }
        analytics = Analytics(configuration: configuration)
        analytics.add(plugin: PrivacyPlugin())
        if !options.enabled { analytics.enabled = false }
    }

    func identify(_ person: Person) {
        queue.async { [self] in
            let asked = turn
            guard analytics.enabled, let body = try? person.json(), let fingerprint = try? person.fingerprint(salt: salt()), memory.string(forKey: Self.sent) != fingerprint else { return }
            let identifier = Identifier(post: post) { [queue] wait, next in queue.asyncAfter(deadline: .now() + wait, execute: next) }
            identifier.contact(of: body) { [self] contact in
                queue.async { [self] in
                    guard asked == turn, let contact else { return }
                    analytics.identify(userId: contact)
                    memory.set(fingerprint, forKey: Self.sent)
                }
            }
        }
    }

    func reset() {
        queue.sync {
            turn += 1
            memory.removeObject(forKey: Self.sent)
            analytics.reset()
        }
    }

    private func salt() -> String {
        if let kept = memory.string(forKey: Self.salted) { return kept }
        let made = UUID().uuidString
        memory.set(made, forKey: Self.salted)
        return made
    }

    private func post(_ body: Data, done: @escaping (Answer) -> Void) {
        var request = URLRequest(url: identifyURL, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        URLSession.shared.dataTask(with: request) { data, response, _ in
            done(Answer(code: (response as? HTTPURLResponse)?.statusCode, body: data ?? Data()))
        }.resume()
    }

    private static let salted = "salt"
    private static let sent = "sent"
}
