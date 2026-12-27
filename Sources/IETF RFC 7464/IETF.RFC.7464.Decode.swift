import ASCII
public import Byte
public import IETF_RFC_8259
import Stream

extension IETF.RFC.`7464` {

    public enum Decode {}
}

extension IETF.RFC.`7464`.Decode {

    public static func parse(
        _ bytes: Span<Byte>
    ) -> [Result<IETF.RFC.`8259`.Value, IETF.RFC.`7464`.Error>] {
        var decoder = IETF.RFC.`7464`.Decoder()
        var elements: [IETF.RFC.`7464`.Decoder.Message] = []
        var marks = 0
        for index in bytes.indices where bytes[index].bitPattern == ASCII.Character.Control.rs { marks += 1 }
        elements.reserveCapacity(marks)
        var rest = bytes
        while true {
            let used: Int
            switch decoder.decode(rest) {
            case .message(let element, let consumed):
                elements.append(element)
                used = consumed

            case .skipped(let consumed):
                used = consumed

            case .more:
                if let last = decoder.end(rest) { elements.append(last) }
                return elements
            }
            rest = rest.extracting(droppingFirst: used)
        }
    }

    public static func parse(_ bytes: [Byte]) -> [Result<IETF.RFC.`8259`.Value, IETF.RFC.`7464`.Error>] {
        parse(bytes.span)
    }
}
