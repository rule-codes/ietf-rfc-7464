#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_7464
    import Testing

    extension Allocations {
        static let sequence: [Byte] = [0x1E, 0x31, 0x0A].map { Byte(bitPattern: $0) }

        @Test
        func `IETF.RFC.7464 reads a sequence from a span`() {
            Self.record("IETF.RFC.`7464`.Decode.parse(_: Span<Byte>)", expected: 1) {
                Benchmark.consume(IETF.RFC.`7464`.Decode.parse(Self.sequence.span))
            }
            Self.record("IETF.RFC.`7464`.Decoder.decode(_:)", expected: 0) {
                var decoder = IETF.RFC.`7464`.Decoder()
                Benchmark.consume(decoder.decode(Self.sequence.span))
            }
            Self.record("IETF.RFC.`7464`.Decoder.end(_:)", expected: 0) {
                var decoder = IETF.RFC.`7464`.Decoder()
                Benchmark.consume(decoder.end(Self.sequence.span))
            }
        }

        @Test
        func `IETF.RFC.7464 writes an element into a buffer with room`() {
            var buffer: [UInt8] = []
            buffer.reserveCapacity(64)
            Self.record("IETF.RFC.`7464`.Encode.encode(_:into:options:)", expected: 0) {
                buffer.removeAll(keepingCapacity: true)
                IETF.RFC.`7464`.Encode.encode(.null, into: &buffer)
            }
            Benchmark.consume(buffer)
        }
    }
#endif
