public import IETF_RFC_8259

extension IETF.RFC.`7464` {

    public enum Error: Swift::Error, Hashable {

        case unmarked

        case malformed(IETF.RFC.`8259`.Error)

        case truncated(IETF.RFC.`8259`.Value)

        case trailing
    }
}

extension IETF.RFC.`7464`.Error: CustomStringConvertible {

    public var description: Swift::String {
        switch self {
        case .unmarked: "Bytes before the first record separator"
        case .malformed(let error): "Not a JSON text: \(error)"
        case .truncated(let value): "Possibly cut, no white space after \(value)"
        case .trailing: "Bytes after a JSON text, before the next record separator"
        }
    }
}
