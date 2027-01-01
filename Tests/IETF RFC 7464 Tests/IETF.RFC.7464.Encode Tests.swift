import IETF_RFC_7464
import Testing

@Suite struct `IETF.RFC.7464.Encode Tests` {

    @Test func `an element is written after a separator and before a line feed`() {
        #expect(IETF.RFC.`7464`.Encode.encode(["a": 1]) == `IETF.RFC.7464 Tests`.bytes("~{\"a\":1}\n"))
        var buffer = IETF.RFC.`7464`.Encode.encode(1)
        IETF.RFC.`7464`.Encode.encode("b", into: &buffer)
        #expect(buffer == `IETF.RFC.7464 Tests`.bytes("~1\n~\"b\"\n"))
    }

    @Test func `what is written is read back, also over several lines`() {
        let values: [`IETF.RFC.7464 Tests`.Value] = [nil, true, -2.5, "a\n\u{1E}", [], ["a": [1, ["b": "}"]]]]
        for options in [IETF.RFC.`8259`.Encode.Options(), IETF.RFC.`8259`.Encode.Options(prettyPrint: true)] {
            var buffer: [Byte] = []
            for value in values { IETF.RFC.`7464`.Encode.encode(value, into: &buffer, options: options) }
            #expect(IETF.RFC.`7464`.Decode.parse(buffer) == values.map { .success($0) })
        }
    }
}
