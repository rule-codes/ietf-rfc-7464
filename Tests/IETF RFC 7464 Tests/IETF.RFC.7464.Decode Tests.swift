import IETF_RFC_7464
import Testing

@Suite struct `IETF.RFC.7464.Decode Tests` {

    @Test func `a sequence is read whole`() {
        #expect(`IETF.RFC.7464 Tests`.elements("~{\"a\":1}\n~[true,null]\n~\"b\"\n") == [.success(["a": 1]), .success([true, nil]), .success("b")])
        #expect(`IETF.RFC.7464 Tests`.elements("").isEmpty)
    }

    @Test func `a sequence cut at any byte keeps every element before the cut`() {
        let input = `IETF.RFC.7464 Tests`.examples.flatMap(\.bytes)
        var ends: [Int] = []
        for example in `IETF.RFC.7464 Tests`.examples { ends.append((ends.last ?? 0) + example.bytes.count) }
        for count in 0...input.count {
            let elements = IETF.RFC.`7464`.Decode.parse([Byte](input[..<count]))
            let whole = ends.count { $0 <= count }
            #expect(elements.prefix(whole).elementsEqual(`IETF.RFC.7464 Tests`.examples[..<whole].map(\.message)))
            #expect(elements.count <= whole + 1)
        }
    }

    @Test func `a separator inside a string ends the element`() {
        let elements = `IETF.RFC.7464 Tests`.elements("~\"a~\"b\"\n")
        #expect(elements.count == 2)
        #expect(`IETF.RFC.7464 Tests`.isMalformed(elements.first))
        #expect(elements.last == .success("b"))
    }

    @Test func `a string, an array or an object needs no white space after it`() {
        #expect(`IETF.RFC.7464 Tests`.elements("~\"foo\"~[1]~{\"a\":1}") == [.success("foo"), .success([1]), .success(["a": 1])])
    }

    @Test func `separators with nothing between them give no element`() {
        #expect(`IETF.RFC.7464 Tests`.elements("~~~1\n~~2\n~~") == [.success(1), .success(2)])
        #expect(`IETF.RFC.7464 Tests`.elements("~~").isEmpty)
    }

    @Test func `a span of bytes is read whole`() {
        #expect(IETF.RFC.`7464`.Decode.parse(`IETF.RFC.7464 Tests`.bytes("~1\n~2\n").span) == [.success(1), .success(2)])
    }

    @Test func `white space before a text is no text of its own`() {
        #expect(`IETF.RFC.7464 Tests`.elements("~\n \n1\n~\n[\n]\n") == [.success(1), .success([])])
    }
}
