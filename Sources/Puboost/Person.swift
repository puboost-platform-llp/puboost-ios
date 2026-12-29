import CryptoKit
import Foundation

/// Who is using the app, as `Puboost.identify` was told.
struct Person: Encodable, Equatable {
    let phone: String?
    let email: String?
    let name: String?
    let fields: [String: String]?

    /// Reads what the app knows, or gives `nil` with neither a phone nor an email, since Puboost could not tell who they are.
    init?(phone: String?, email: String?, name: String?, fields: [String: String]) {
        self.phone = Self.filled(phone)
        self.email = Self.filled(email)
        self.name = Self.filled(name)
        self.fields = fields.isEmpty ? nil : fields
        if self.phone == nil && self.email == nil { return nil }
    }

    /// The request Puboost reads, always in the same order.
    func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }

    /// Says whether the same person was already sent, without keeping their details on the phone.
    func fingerprint(salt: String) throws -> String {
        SHA256.hash(data: Data(salt.utf8) + (try json())).map { String(format: "%02x", $0) }.joined()
    }

    private static func filled(_ text: String?) -> String? {
        guard let kept = text?.trimmingCharacters(in: .whitespacesAndNewlines), !kept.isEmpty else { return nil }
        return kept
    }
}
