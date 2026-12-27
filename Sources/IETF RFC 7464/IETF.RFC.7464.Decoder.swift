import ASCII
public import Byte
public import IETF_RFC_8259
public import Stream

extension IETF.RFC.`7464` {

    public struct Decoder: Sendable {

        var place = Place.start

        var scan = Scan()

        public init() {}
    }
}

extension IETF.RFC.`7464`.Decoder: Stream.Decoder {

    public typealias Message = Result<IETF.RFC.`8259`.Value, IETF.RFC.`7464`.Error>

    public mutating func decode(_ input: Span<Byte>) throws(Never) -> sending Stream.Decoded<Message> {
        guard !input.isEmpty else { return .more(consumed: 0) }
        guard input[0].bitPattern == ASCII.Character.Control.rs else { return outside(input) }
        let marks = Self.count(input) { $0 == ASCII.Character.Control.rs }
        if marks > 1 { return .skipped(consumed: marks - 1) }
        while scan.next < input.count {
            let byte = input[scan.next].bitPattern
            if byte == ASCII.Character.Control.rs {
                let consumed = scan.next
                return .message(finish(input.extracting(first: consumed)), consumed: consumed)
            }
            scan.take(byte)
            if byte == ASCII.Character.Control.lf, scan.isWhole {
                let consumed = scan.next
                return .message(finish(input.extracting(first: consumed)), consumed: consumed)
            }
        }
        return .more(consumed: 0)
    }

    public mutating func end(_ rest: Span<Byte>) throws(Never) -> sending Message? {
        guard rest.count > 1 else { return nil }
        return finish(rest)
    }
}

extension IETF.RFC.`7464`.Decoder {

    static func count(_ input: Span<Byte>, while matches: (UInt8) -> Bool) -> Int {
        for index in input.indices where !matches(input[index].bitPattern) { return index }
        return input.count
    }

    mutating func outside(_ input: Span<Byte>) -> Stream.Decoded<Message> {
        switch place {
        case .start:
            place = .failed
            return .message(.failure(.unmarked), consumed: 1)

        case .read:
            let space = Self.count(input, while: ASCII.Classification.isWhitespace)
            guard space == 0 else { return .skipped(consumed: space) }
            place = .failed
            return .message(.failure(.trailing), consumed: 1)

        case .failed:
            return .skipped(consumed: Self.count(input) { $0 != ASCII.Character.Control.rs })
        }
    }

    mutating func finish(_ marked: Span<Byte>) -> Message {
        scan = Scan()
        let message = Self.read(marked.extracting(droppingFirst: 1))
        place = if case .success = message { .read } else { .failed }
        return message
    }

    static func read(_ text: Span<Byte>) -> Message {
        let value: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) { value = try IETF.RFC.`8259`.Decode.parse(text) } catch {
            return .failure(.malformed(error))
        }
        switch value {
        case .string, .array, .object: return .success(value)

        case .null, .bool, .number:
            guard Self.count(text.extracting(last: 1), while: ASCII.Classification.isWhitespace) == 1 else {
                return .failure(.truncated(value))
            }
            return .success(value)
        }
    }
}
