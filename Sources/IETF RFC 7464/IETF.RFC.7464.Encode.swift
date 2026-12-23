import ASCII
public import IETF_RFC_8259

extension IETF.RFC.`7464` {

    @frozen public enum Encode {}
}

extension IETF.RFC.`7464`.Encode {

    public static func encode<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer,
        options: IETF.RFC.`8259`.Encode.Options = IETF.RFC.`8259`.Encode.Options()
    ) where Buffer.Element == UInt8 {
        buffer.append(ASCII.Character.Control.rs)
        IETF.RFC.`8259`.Encode.encode(value, into: &buffer, options: options)
        buffer.append(ASCII.Character.Control.lf)
    }

    public static func encode(
        _ value: IETF.RFC.`8259`.Value,
        options: IETF.RFC.`8259`.Encode.Options = IETF.RFC.`8259`.Encode.Options()
    ) -> [UInt8] {
        var buffer: [UInt8] = []
        encode(value, into: &buffer, options: options)
        return buffer
    }
}
