import Foundation
import os

/// Sends your app's visits and events to Puboost.
///
/// Call `start` once, as your app launches. Nothing here stops your app: a mistake is written to the log under `Puboost`.
public enum Puboost {
    /// This library's version.
    public static let version = "1.0.0"

    private static let lock = NSLock()
    private static var running: Running?

    /// Starts sending. A second call does nothing.
    /// - Parameters:
    ///   - key: The key Puboost shows for this app.
    ///   - options: Settings most apps leave alone.
    public static func start(key: String, options: PuboostOptions = PuboostOptions()) {
        lock.lock()
        defer { lock.unlock() }
        guard running == nil else { return }
        guard let parts = AppKey(key), let site = URL(string: "\(options.siteURL)/api/identify/\(parts.sourceId)") else {
            return log("That isn't a Puboost app key, so nothing will be sent. Copy it again from Puboost, Data sources.")
        }
        running = Running(key: parts, identifyURL: site, options: options)
    }

    /// Says a screen was opened.
    /// - Parameters:
    ///   - name: The screen, such as `Home`.
    ///   - properties: Anything else about it.
    public static func screen(_ name: String, _ properties: [String: Any] = [:]) {
        started { $0.analytics.screen(title: name, properties: properties) }
    }

    /// Says the person did something.
    /// - Parameters:
    ///   - name: What they did, such as `order_placed`.
    ///   - properties: Its details, such as an order's id, value and currency. Leave out emails and phone numbers: give
    ///     those to `identify`.
    public static func track(_ name: String, _ properties: [String: Any] = [:]) {
        started { $0.analytics.track(name: name, properties: properties) }
    }

    /// Says who is using the app, after they sign in or give you their details. Puboost finds them in Contacts, or adds
    /// them, and joins what they did before. It is not a yes to marketing.
    /// - Parameters:
    ///   - phone: Their mobile number, with the country code.
    ///   - email: Their email address. A phone or an email is needed.
    ///   - name: Their name.
    ///   - fields: Anything else to keep on their contact, such as a city.
    public static func identify(phone: String? = nil, email: String? = nil, name: String? = nil, fields: [String: String] = [:]) {
        started {
            guard let person = Person(phone: phone, email: email, name: name, fields: fields) else { return log("identify needs a phone number or an email.") }
            $0.identify(person)
        }
    }

    /// Forgets who is using the app. Call it when they sign out.
    public static func reset() {
        started { $0.reset() }
    }

    /// Turns sending on or off, such as after the person answers your consent screen. Your app keeps their answer and
    /// passes it each time it starts.
    /// - Parameter enabled: Whether to send.
    public static func setEnabled(_ enabled: Bool) {
        started { $0.analytics.enabled = enabled }
    }

    /// Sends what is waiting now, instead of within 30 seconds.
    public static func flush() {
        started { $0.analytics.flush() }
    }

    private static func started(_ act: (Running) -> Void) {
        lock.lock()
        let now = running
        lock.unlock()
        if let now { act(now) } else { log("Call Puboost.start first.") }
    }

    private static func log(_ message: String) {
        os_log("%{public}@", log: OSLog(subsystem: "com.puboost", category: "Puboost"), type: .error, message)
    }
}
