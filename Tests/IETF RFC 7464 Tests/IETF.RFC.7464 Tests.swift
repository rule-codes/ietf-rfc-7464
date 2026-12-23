import IETF_RFC_7464
import Stream_Test_Support
import Testing

@Suite struct `IETF.RFC.7464 Tests` {

    typealias Value = IETF.RFC.`8259`.Value

    typealias Element = Result<Value, IETF.RFC.`7464`.Error>

    typealias Example = (bytes: [Byte], message: Element)

    typealias Messages = Stream.Messages<Stream.Memory.Reader, IETF.RFC.`7464`.Decoder>

    static func bytes(_ text: Swift::String) -> [Byte] {
        text.utf8.map { Byte(bitPattern: $0 == UInt8(ascii: "~") ? 0x1E : $0) }
    }

    static func elements(_ text: Swift::String) -> [Element] {
        IETF.RFC.`7464`.Decode.parse(bytes(text))
    }

    static func streamed(_ input: [Byte], piece: Cardinal) async throws(Messages.Failure) -> [Element] {
        let pair = Stream.Memory.pair(capacity: 1024)
        #expect(await Stream.Laws.finish(pair.first.writer, sending: input) == nil)
        var messages = Messages(pair.second.reader, IETF.RFC.`7464`.Decoder(), limit: 1024, piece: piece)
        var elements: [Element] = []
        while let element = try await messages.next() { elements.append(element) }
        return elements
    }

    static func isMalformed(_ element: Element?) -> Bool {
        if case .failure(.malformed) = element { true } else { false }
    }

    static let examples: [Example] = [
        (bytes("~{\"a\":[1,\"}\\\"\"]}\n"), .success(["a": [1, "}\""]])),
        (bytes("~123\n"), .success(123)),
        (bytes("~[\n 1,\n 2\n]\n"), .success([1, 2])),
        (bytes("~\"é\"\r\n"), .success("é")),
    ]

    @Test func `a sequence is read whole`() {
        #expect(Self.elements("~{\"a\":1}\n~[true,null]\n~\"b\"\n") == [.success(["a": 1]), .success([true, nil]), .success("b")])
        #expect(Self.elements("").isEmpty)
    }

    @Test func `the decoder keeps the laws of a message layer`() async {
        let decoder = IETF.RFC.`7464`.Decoder()
        #expect(await Stream.Laws.pieces(of: decoder, Self.examples) == nil)
        for example in Self.examples {
            #expect(await Stream.Laws.limit(of: decoder, example) == nil)
            #expect(await Stream.Laws.surrender(of: decoder, example) == nil)
        }
        #expect(await Stream.Laws.skipping(of: decoder, Self.bytes("~"), Self.examples[1]) == nil)
        #expect(await Stream.Laws.skipping(of: decoder, Self.bytes(" \n"), Self.examples[1]) == nil)
    }

    @Test(arguments: [
        "~{\"a\":[1,\"}\\\"\"]}\n~123\n~~true\n~[\n1,\n2]\n~\"b\"\n",
        "x~{\"a\":~1~null\n~{}\n{}\n~bad\nworse\n~]\n~ \n~\"a\nb\"\n~7",
    ])
    func `an input cut at every byte gives the same elements in pieces as whole`(text: Swift::String) async throws {
        let input = Self.bytes(text)
        for count in 0...input.count {
            let cut = [Byte](input[..<count])
            let whole = IETF.RFC.`7464`.Decode.parse(cut)
            for piece: Cardinal in [1, 2, 3, 7, 64] {
                let pieces = try await Self.streamed(cut, piece: piece)
                #expect(pieces == whole, "\(count) bytes in pieces of \(piece)")
            }
        }
    }

    @Test func `a sequence cut at any byte keeps every element before the cut`() {
        let input = Self.examples.flatMap(\.bytes)
        var ends: [Int] = []
        for example in Self.examples { ends.append((ends.last ?? 0) + example.bytes.count) }
        for count in 0...input.count {
            let elements = IETF.RFC.`7464`.Decode.parse([Byte](input[..<count]))
            let whole = ends.count { $0 <= count }
            #expect(elements.prefix(whole).elementsEqual(Self.examples[..<whole].map(\.message)))
            #expect(elements.count <= whole + 1)
        }
    }

    @Test func `a malformed text is a failure, and reading goes on at the next separator`() {
        let elements = Self.elements("~1\n~{\"a\":~truefalse\n~bad\nworse\n~2\n")
        #expect(elements.count == 5)
        #expect(elements.first == .success(1))
        #expect(elements.dropFirst().dropLast().allSatisfy(Self.isMalformed))
        #expect(elements.last == .success(2))
    }

    @Test func `a separator inside a string ends the element`() {
        let elements = Self.elements("~\"a~\"b\"\n")
        #expect(elements.count == 2)
        #expect(Self.isMalformed(elements.first))
        #expect(elements.last == .success("b"))
    }

    @Test func `a byte that begins no JSON text is a failure`() {
        let elements = IETF.RFC.`7464`.Decode.parse(Self.bytes("~") + [Byte(bitPattern: 0xFF)] + Self.bytes("\n~1\n"))
        #expect(elements.count == 2)
        #expect(Self.isMalformed(elements.first))
        #expect(elements.last == .success(1))
    }

    @Test func `bytes before the first separator are one failure`() {
        #expect(Self.elements("1\n2\n~3\n") == [.failure(.unmarked), .success(3)])
    }

    @Test func `bytes after a whole text are one failure, white space is none`() {
        #expect(Self.elements("~{}\n{}\n[]\n~3\n") == [.success([:]), .failure(.trailing), .success(3)])
        #expect(Self.elements("~{}\n \t\r\n~3\n") == [.success([:]), .success(3)])
    }

    @Test(arguments: [("123", 123), ("-1.5", -1.5), ("true", true), ("false", false), ("null", nil)] as [(Swift::String, Value)])
    func `a number, true, false or null without white space after it is possibly cut`(text: Swift::String, value: Value) {
        #expect(Self.elements("~\(text)~1\n") == [.failure(.truncated(value)), .success(1)])
        #expect(Self.elements("~\(text)") == [.failure(.truncated(value))])
        for space in [" ", "\t", "\n", "\r"] {
            #expect(Self.elements("~\(text)\(space)~1\n") == [.success(value), .success(1)])
            #expect(Self.elements("~\(text)\(space)") == [.success(value)])
        }
    }

    @Test func `a string, an array or an object needs no white space after it`() {
        #expect(Self.elements("~\"foo\"~[1]~{\"a\":1}") == [.success("foo"), .success([1]), .success(["a": 1])])
    }

    @Test func `separators with nothing between them give no element`() {
        #expect(Self.elements("~~~1\n~~2\n~~") == [.success(1), .success(2)])
        #expect(Self.elements("~~").isEmpty)
    }

    @Test func `an element of white space alone is a malformed text`() {
        let elements = Self.elements("~\n~1\n")
        #expect(elements.count == 2)
        #expect(Self.isMalformed(elements.first))
    }

    @Test func `a text comes out at its line feed, before the next separator`() async throws {
        let pair = Stream.Memory.pair()
        var writer = pair.first.writer
        try await Stream.Laws.send(&writer, Self.bytes("~{\"a\":1}\n"))
        var messages = Messages(pair.second.reader, IETF.RFC.`7464`.Decoder(), limit: 64)
        let first = try await messages.next()
        #expect(first == .success(["a": 1]))
        #expect(await Stream.Laws.finish(writer, sending: Self.bytes("~2\n")) == nil)
        let second = try await messages.next()
        #expect(second == .success(2))
        let end = try await messages.next()
        #expect(end == nil)
    }

    @Test func `an element is written after a separator and before a line feed`() {
        #expect(IETF.RFC.`7464`.Encode.encode(["a": 1]) == [0x1E] + Swift::Array("{\"a\":1}\n".utf8))
        var buffer = IETF.RFC.`7464`.Encode.encode(1)
        IETF.RFC.`7464`.Encode.encode("b", into: &buffer)
        #expect(buffer == [0x1E, 0x31, 0x0A, 0x1E, 0x22, 0x62, 0x22, 0x0A])
    }

    @Test func `what is written is read back, also over several lines`() {
        let values: [Value] = [nil, true, -2.5, "a\n\u{1E}", [], ["a": [1, ["b": "}"]]]]
        for options in [IETF.RFC.`8259`.Encode.Options(), IETF.RFC.`8259`.Encode.Options(prettyPrint: true)] {
            var buffer: [UInt8] = []
            for value in values { IETF.RFC.`7464`.Encode.encode(value, into: &buffer, options: options) }
            #expect(IETF.RFC.`7464`.Decode.parse(buffer.map { Byte(bitPattern: $0) }) == values.map { .success($0) })
        }
    }

    @Test func `the media type is application/json-seq`() {
        #expect(IETF.RFC.`7464`.mediaType.description == "application/json-seq")
    }
}
