#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Stanford_PLY
    import Testing

    extension Allocations {
        @Test
        func `A line copies its text into its bytes`() {
            let text = "scanned by a laser"
            Self.record("Stanford.PLY.Line.init(_: String)", expected: 1) {
                Benchmark.consume(Stanford.PLY.Line(text))
            }
        }

        @Test
        func `A document is written into a buffer that has room`() throws {
            let x = Stanford.PLY.Property(.x, .scalar(.float([1])))
            let element = try Stanford.PLY.Element(.vertex, count: 1, properties: [x])
            let document = Stanford.PLY(encoding: .ascii, elements: [element])
            var output: [Byte] = []
            output.reserveCapacity(4096)
            Self.record("Stanford.PLY.serialize(into:)", expected: 0) {
                output.removeAll(keepingCapacity: true)
                Benchmark.consume(document.serialize(into: &output))
            }
        }
    }
#endif
