import Foundation
import Segment

/// Takes ids that belong to the phone, not to the visit, off every event before it leaves the phone.
final class PrivacyPlugin: Plugin {
    let type = PluginType.enrichment
    weak var analytics: Analytics?

    func execute<T: RawEvent>(event: T?) -> T? {
        guard var kept = event, let context = kept.context?.dictionaryValue else { return event }
        // Without a clean context the event would carry the phone's ids, so it isn't sent.
        guard let clean = try? JSON(Self.clean(context)) else { return nil }
        kept.context = clean
        return kept
    }

    /// Leaves out the phone's own ids and its name, and says which library sent the event.
    static func clean(_ context: [String: Any]) -> [String: Any] {
        var kept = context
        if let device = kept["device"] as? [String: Any] {
            kept["device"] = device.filter { !["id", "advertisingId", "adTrackingEnabled", "token", "name"].contains($0.key) }
        }
        kept["library"] = ["name": "puboost-ios", "version": Puboost.version]
        return kept
    }
}
