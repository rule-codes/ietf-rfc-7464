import IETF_RFC_7464
import Testing

@Suite struct `IETF.RFC.7464.Error Tests` {

    @Test func `a malformed text is a failure, and reading goes on at the next separator`() {
        let elements = `IETF.RFC.7464 Tests`.elements("~1\n~{\"a\":~truefalse\n~bad\nworse\n~2\n")
        #expect(elements.count == 5)
        #expect(elements.first == .success(1))
        #expect(elements.dropFirst().dropLast().allSatisfy(`IETF.RFC.7464 Tests`.isMalformed))
        #expect(elements.last == .success(2))
    }

    @Test func `a byte that begins no JSON text is a failure`() {
        let elements = IETF.RFC.`7464`.Decode.parse(`IETF.RFC.7464 Tests`.bytes("~") + [Byte(bitPattern: 0xFF)] + `IETF.RFC.7464 Tests`.bytes("\n~1\n"))
        #expect(elements.count == 2)
        #expect(`IETF.RFC.7464 Tests`.isMalformed(elements.first))
        #expect(elements.last == .success(1))
    }

    @Test func `bytes before the first separator are one failure`() {
        #expect(`IETF.RFC.7464 Tests`.elements("1\n2\n~3\n") == [.failure(.unmarked), .success(3)])
    }

    @Test func `bytes after a whole text are one failure, white space is none`() {
        #expect(`IETF.RFC.7464 Tests`.elements("~{}\n{}\n[]\n~3\n") == [.success([:]), .failure(.trailing), .success(3)])
        #expect(`IETF.RFC.7464 Tests`.elements("~{}\n \t\r\n~3\n") == [.success([:]), .success(3)])
    }

    @Test(arguments: [("123", 123), ("-1.5", -1.5), ("true", true), ("false", false), ("null", nil)] as [(Swift::String, `IETF.RFC.7464 Tests`.Value)])
    func `a number, true, false or null without white space after it is possibly cut`(text: Swift::String, value: `IETF.RFC.7464 Tests`.Value) {
        #expect(`IETF.RFC.7464 Tests`.elements("~\(text)~1\n") == [.failure(.truncated(value)), .success(1)])
        #expect(`IETF.RFC.7464 Tests`.elements("~\(text)") == [.failure(.truncated(value))])
        for space in [" ", "\t", "\n", "\r"] {
            #expect(`IETF.RFC.7464 Tests`.elements("~\(text)\(space)~1\n") == [.success(value), .success(1)])
            #expect(`IETF.RFC.7464 Tests`.elements("~\(text)\(space)") == [.success(value)])
        }
    }

    @Test func `an element of white space alone is a malformed text`() {
        let elements = `IETF.RFC.7464 Tests`.elements("~\n~1\n")
        #expect(elements.count == 2)
        #expect(`IETF.RFC.7464 Tests`.isMalformed(elements.first))
    }

    @Test func `each failure says what was found`() {
        let failures: [IETF.RFC.`7464`.Error] = [.unmarked, .truncated(12), .trailing]
        #expect(
            failures.map(\.description) == [
                "Bytes before the first record separator",
                "Possibly cut, no white space after 12",
                "Bytes after a JSON text, before the next record separator",
            ]
        )
    }

    @Test func `a malformed text says what the JSON reader found`() throws {
        guard case .failure(.malformed(let error)) = `IETF.RFC.7464 Tests`.elements("~bad\n").first else {
            Issue.record("the text is not refused as malformed")
            return
        }
        #expect(IETF.RFC.`7464`.Error.malformed(error).description == "Not a JSON text: \(error)")
    }
}
