import Foundation

/// What Puboost answered: the HTTP status, or `nil` with no connection, and the text.
struct Answer {
    let code: Int?
    let body: Data
}

/// Asks Puboost which contact a person is, trying again when the phone is offline or Puboost is busy.
struct Identifier {
    /// How long to wait before each try, in seconds.
    static let pauses: [TimeInterval] = [0, 2, 10, 30]

    /// Sends the request and hands back the answer.
    let post: (Data, @escaping (Answer) -> Void) -> Void
    /// Runs the next try after a wait.
    let after: (TimeInterval, @escaping () -> Void) -> Void

    /// Finds or adds the contact. `done` gets its id in Puboost, or `nil` when it could not be told.
    func contact(of person: Data, done: @escaping (String?) -> Void) {
        ask(person, attempt: 0, done: done)
    }

    private func ask(_ person: Data, attempt: Int, done: @escaping (String?) -> Void) {
        guard attempt < Self.pauses.count else { return done(nil) }
        let send = {
            post(person) { answer in
                switch answer.code {
                case 200?: done(Self.id(in: answer.body))
                case nil, 429?, .some(500...): ask(person, attempt: attempt + 1, done: done)
                default: done(nil)
                }
            }
        }
        let pause = Self.pauses[attempt]
        if pause == 0 { send() } else { after(pause, send) }
    }

    private static func id(in body: Data) -> String? {
        guard let answer = try? JSONSerialization.jsonObject(with: body) as? [String: Any], let id = answer["id"] as? String, !id.isEmpty else { return nil }
        return id
    }
}
