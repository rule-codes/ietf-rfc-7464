import ASCII
public import Byte
public import IETF_RFC_8259
import Stream

extension IETF.RFC.`7464` {

    @frozen public enum Decode {}
}

extension IETF.RFC.`7464`.Decode {

    public static func parse(
        _ bytes: Span<Byte>
    ) -> [Result<IETF.RFC.`8259`.Value, IETF.RFC.`7464`.Error>] {
        var decoder = IETF.RFC.`7464`.Decoder()
        var elements: [IETF.RFC.`7464`.Decoder.Message] = []
        elements.reserveCapacity(bytes.indices.count { bytes[$0].bitPattern == ASCII.Character.Control.rs })
        var start = 0
        while true {
            let rest = bytes.extracting(start...)
            switch decoder.decode(rest) {
            case .message(let element, let consumed):
                elements.append(element)
                start += consumed

            case .skipped(let consumed):
                start += consumed

            case .more:
                if let last = decoder.end(rest) { elements.append(last) }
                return elements
            }
        }
    }

    public static func parse(_ bytes: [Byte]) -> [Result<IETF.RFC.`8259`.Value, IETF.RFC.`7464`.Error>] {
        parse(bytes.span)
    }
}
