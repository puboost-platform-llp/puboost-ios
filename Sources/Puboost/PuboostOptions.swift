import Foundation

/// Settings for `Puboost.start`. Most apps need none of them.
public struct PuboostOptions {
    /// Set to `false` to send nothing until the person agrees, then call `Puboost.setEnabled`.
    public var enabled: Bool
    /// Whether installs, opens and updates of the app are sent by themselves.
    public var lifecycleEvents: Bool
    /// Where events go. Change it only when Puboost asks you to.
    public var eventsHost: String
    /// Where `Puboost.identify` asks. Change it only when Puboost asks you to.
    public var siteURL: String

    /// Makes the settings, each with the value most apps want.
    public init(enabled: Bool = true, lifecycleEvents: Bool = true, eventsHost: String = "events.puboost.com", siteURL: String = "https://www.puboost.com") {
        self.enabled = enabled
        self.lifecycleEvents = lifecycleEvents
        self.eventsHost = eventsHost
        self.siteURL = siteURL
    }
}
