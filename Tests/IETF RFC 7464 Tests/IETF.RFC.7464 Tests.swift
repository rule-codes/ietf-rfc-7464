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

    @Test func `the media type is application/json-seq`() {
        #expect(IETF.RFC.`7464`.mediaType.description == "application/json-seq")
    }
}
