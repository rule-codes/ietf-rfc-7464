import ASCII
import Byte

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

    mutating func take(_ byte: Byte) {
        next += 1
        if quoted {
            if escaped {
                escaped = false
            } else if byte == ASCII.Code.backslash.byte {
                escaped = true
            } else if byte == ASCII.Code.quotationMark.byte {
                quoted = false
            }
            return
        }
        switch byte {
        case ASCII.Code.quotationMark.byte: quoted = true
        case ASCII.Code.leftBrace.byte, ASCII.Code.leftBracket.byte: depth += 1
        case ASCII.Code.rightBrace.byte, ASCII.Code.rightBracket.byte: depth -= 1
        default: break
        }
        if !ASCII.Classification.isWhitespace(byte) { begun = true }
    }
}
