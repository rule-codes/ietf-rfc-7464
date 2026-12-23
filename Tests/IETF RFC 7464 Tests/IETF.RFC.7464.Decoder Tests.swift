import IETF_RFC_7464
import Stream_Test_Support
import Testing

@Suite struct `IETF.RFC.7464.Decoder Tests` {

    @Test func `the decoder keeps the laws of a message layer`() async {
        let decoder = IETF.RFC.`7464`.Decoder()
        #expect(await Stream.Laws.pieces(of: decoder, `IETF.RFC.7464 Tests`.examples) == nil)
        for example in `IETF.RFC.7464 Tests`.examples {
            #expect(await Stream.Laws.limit(of: decoder, example) == nil)
            #expect(await Stream.Laws.surrender(of: decoder, example) == nil)
        }
        #expect(await Stream.Laws.skipping(of: decoder, `IETF.RFC.7464 Tests`.bytes("~"), `IETF.RFC.7464 Tests`.examples[1]) == nil)
        #expect(await Stream.Laws.skipping(of: decoder, `IETF.RFC.7464 Tests`.bytes(" \n"), `IETF.RFC.7464 Tests`.examples[1]) == nil)
    }

    @Test(arguments: [
        "~{\"a\":[1,\"}\\\"\"]}\n~123\n~~true\n~[\n1,\n2]\n~\"b\"\n",
        "x~{\"a\":~1~null\n~{}\n{}\n~bad\nworse\n~]\n~ \n~\"a\nb\"\n~7",
    ])
    func `an input cut at every byte gives the same elements in pieces as whole`(text: Swift::String) async throws {
        let input = `IETF.RFC.7464 Tests`.bytes(text)
        for count in 0...input.count {
            let cut = [Byte](input[..<count])
            let whole = IETF.RFC.`7464`.Decode.parse(cut)
            for piece: Cardinal in [1, 2, 3, 7, 64] {
                let pieces = try await `IETF.RFC.7464 Tests`.streamed(cut, piece: piece)
                #expect(pieces == whole, "\(count) bytes in pieces of \(piece)")
            }
        }
    }

    @Test func `a text comes out at its line feed, before the next separator`() async throws {
        let pair = Stream.Memory.pair()
        var writer = pair.first.writer
        try await Stream.Laws.send(&writer, `IETF.RFC.7464 Tests`.bytes("~{\"a\":1}\n"))
        var messages = `IETF.RFC.7464 Tests`.Messages(pair.second.reader, IETF.RFC.`7464`.Decoder(), limit: 64)
        let first = try await messages.next()
        #expect(first == .success(["a": 1]))
        #expect(await Stream.Laws.finish(writer, sending: `IETF.RFC.7464 Tests`.bytes("~2\n")) == nil)
        let second = try await messages.next()
        #expect(second == .success(2))
        let end = try await messages.next()
        #expect(end == nil)
    }

    @Test func `a text is given with the bytes it used, and the last one at the end`() {
        var decoder = IETF.RFC.`7464`.Decoder()
        let input = `IETF.RFC.7464 Tests`.bytes("~1\n~[2]")
        #expect(decoder.decode(input.span) == .message(.success(1), consumed: 3))
        #expect(decoder.decode(input.span.extracting(3...)) == .more(consumed: 0))
        #expect(decoder.end(input.span.extracting(3...)) == .success([2]))
    }
}
