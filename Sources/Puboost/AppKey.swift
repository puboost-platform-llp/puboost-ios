import Foundation

/// The key Puboost shows for one app: `<source id>.<write key>`.
struct AppKey: Equatable {
    /// The app's source in Puboost, which `Puboost.identify` names.
    let sourceId: String
    /// The key its events are sent with.
    let writeKey: String

    /// Reads the key as pasted, or gives `nil` when it isn't a Puboost app key.
    init?(_ text: String) {
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 36, let source = UUID(uuidString: String(parts[0])) else { return nil }
        let halves = parts[1].split(separator: ":", omittingEmptySubsequences: false)
        guard halves.count == 2, halves.allSatisfy({ !$0.isEmpty && $0.rangeOfCharacter(from: Self.refused) == nil }) else { return nil }
        sourceId = source.uuidString.lowercased()
        writeKey = String(parts[1])
    }

    private static let refused = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "/"))
}
