import ASCII

extension IETF.RFC.`7464`.Decoder {

    struct Scan: Sendable {

        var next = 1

        var depth = 0

        var begun = false

        var quoted = false

        var escaped = false
    }
}

extension IETF.RFC.`7464`.Decoder.Scan {

    var isWhole: Bool { begun && !quoted && depth <= 0 }

    mutating func take(_ byte: UInt8) {
        next += 1
        if quoted {
            if escaped {
                escaped = false
            } else if byte == UInt8(ascii: "\\") {
                escaped = true
            } else if byte == UInt8(ascii: "\"") {
                quoted = false
            }
            return
        }
        switch byte {
        case UInt8(ascii: "\""): quoted = true
        case UInt8(ascii: "{"), UInt8(ascii: "["): depth += 1
        case UInt8(ascii: "}"), UInt8(ascii: "]"): depth -= 1
        default: break
        }
        if !ASCII.Classification.isWhitespace(byte) { begun = true }
    }
}
