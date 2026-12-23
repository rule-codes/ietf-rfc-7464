public import IETF_RFC
public import IETF_RFC_6838

extension IETF.RFC {

    @frozen public enum `7464` {}
}

extension IETF.RFC.`7464` {

    public static let mediaType = IETF.RFC.`6838`.MediaType(
        type: .application,
        subtype: .jsonSequence
    )
}

extension IETF.RFC.`6838`.MediaType.Name {

    static let jsonSequence = Self(__unchecked: (), rawValue: "json-seq")
}
