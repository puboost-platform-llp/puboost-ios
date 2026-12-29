import XCTest
@testable import Puboost

private let source = "0a1b2c3d-0000-4000-8000-00000000abcd"

final class AppKeyTests: XCTestCase {
    func testReadsAKeyAsPasted() {
        let key = AppKey(" \(source.uppercased()).id:secret\n")
        XCTAssertEqual(key?.sourceId, source)
        XCTAssertEqual(key?.writeKey, "id:secret")
    }

    func testRefusesAnythingElse() {
        for bad in ["", "id:secret", source, "\(source).", "\(source).secret", "\(source).a:b:c", "\(source).a: b", "x.\(source).a:b", "\(source).a:/b"] {
            XCTAssertNil(AppKey(bad), bad)
        }
    }
}

final class PersonTests: XCTestCase {
    private func text(_ person: Person?) throws -> String? { try person.map { String(decoding: try $0.json(), as: UTF8.self) } }

    func testNeedsAPhoneOrAnEmail() throws {
        XCTAssertNil(Person(phone: nil, email: " ", name: "Asha", fields: ["city": "Pune"]))
        XCTAssertEqual(try text(Person(phone: " +915550012345 ", email: "", name: nil, fields: [:])), #"{"phone":"+915550012345"}"#)
    }

    func testSendsEverythingKnownInAFixedOrder() throws {
        let person = Person(phone: nil, email: "asha@example.in", name: "Asha", fields: ["plan": "Gold", "city": "Pune"])
        XCTAssertEqual(try text(person), #"{"email":"asha@example.in","fields":{"city":"Pune","plan":"Gold"},"name":"Asha"}"#)
    }

    func testFingerprintsDifferByPersonAndPhone() throws {
        let one = try XCTUnwrap(Person(phone: nil, email: "a@example.in", name: nil, fields: [:]))
        let two = try XCTUnwrap(Person(phone: nil, email: "b@example.in", name: nil, fields: [:]))
        XCTAssertEqual(try one.fingerprint(salt: "s"), try one.fingerprint(salt: "s"))
        XCTAssertNotEqual(try one.fingerprint(salt: "s"), try one.fingerprint(salt: "t"))
        XCTAssertNotEqual(try one.fingerprint(salt: "s"), try two.fingerprint(salt: "s"))
    }
}

final class IdentifierTests: XCTestCase {
    private func ask(_ answers: [(Int?, String)]) -> (contact: String?, waits: [TimeInterval]) {
        var left = answers
        var waits: [TimeInterval] = []
        var result: String?
        var answered = false
        let identifier = Identifier(
            post: { _, done in
                let (code, body) = left.removeFirst()
                done(Answer(code: code, body: Data(body.utf8)))
            },
            after: { wait, next in
                waits.append(wait)
                next()
            }
        )
        identifier.contact(of: Data()) {
            result = $0
            answered = true
        }
        XCTAssertTrue(answered)
        XCTAssertTrue(left.isEmpty)
        return (result, waits)
    }

    func testGivesTheContact() {
        let answer = ask([(200, #"{"id":"c1"}"#)])
        XCTAssertEqual(answer.contact, "c1")
        XCTAssertEqual(answer.waits, [])
    }

    func testTriesAgainWhenOfflineOrBusy() {
        let answer = ask([(nil, ""), (503, ""), (429, ""), (200, #"{"id":"c1"}"#)])
        XCTAssertEqual(answer.contact, "c1")
        XCTAssertEqual(answer.waits, [2, 10, 30])
    }

    func testGivesUpAfterFourTriesOrARefusal() {
        XCTAssertNil(ask([(nil, ""), (nil, ""), (nil, ""), (nil, "")]).contact)
        XCTAssertNil(ask([(204, "")]).contact)
        XCTAssertNil(ask([(403, "")]).contact)
    }

    func testNeverTakesAnAnswerItCannotRead() {
        for body in ["", "[]", "{}", "{", #"{"id":7}"#, #"{"id":""}"#] { XCTAssertNil(ask([(200, body)]).contact, body) }
    }
}

final class PrivacyTests: XCTestCase {
    func testTakesThePhonesOwnIdsOff() {
        let clean = PrivacyPlugin.clean(["device": ["id": "x", "advertisingId": "y", "name": "Asha's iPhone", "model": "iPhone16,1", "type": "ios"], "locale": "en-IN"])
        XCTAssertEqual(clean["device"] as? [String: String], ["model": "iPhone16,1", "type": "ios"])
        XCTAssertEqual(clean["locale"] as? String, "en-IN")
        XCTAssertEqual(clean["library"] as? [String: String], ["name": "puboost-ios", "version": Puboost.version])
        XCTAssertEqual(Set(PrivacyPlugin.clean([:]).keys), ["library"])
    }
}

final class StartTests: XCTestCase {
    func testAMistakeNeverStopsTheApp() {
        Puboost.track("too_early")
        Puboost.start(key: "not a key")
        Puboost.track("still_too_early", ["value": 1])
        Puboost.identify(phone: "+915550012345")
        Puboost.reset()
    }
}

/// Sends a sample visit to a real Puboost source. It runs only when `PUBOOST_LIVE_KEY` names one.
final class LiveTests: XCTestCase {
    func testSendsASampleVisit() throws {
        guard let key = ProcessInfo.processInfo.environment["PUBOOST_LIVE_KEY"], !key.isEmpty else { throw XCTSkip("No live key") }
        Puboost.start(key: key)
        Puboost.screen("Home")
        Puboost.track("sample_order", ["order_id": "1042", "value": 499, "currency": "INR"])
        Puboost.identify(phone: "+915550012345", name: "Sample Shopper")
        Thread.sleep(forTimeInterval: 8)
        Puboost.flush()
        Thread.sleep(forTimeInterval: 8)
    }
}
