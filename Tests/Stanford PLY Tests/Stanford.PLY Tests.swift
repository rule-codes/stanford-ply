import Byte
import Stanford_PLY
import Testing

@Suite
struct `Stanford.PLY Tests` {
    fileprivate static func bytes(_ text: String) -> [Byte] { Array(utf8: text) }

    fileprivate static func name(_ text: String) throws -> Stanford.PLY.Name {
        try #require(Stanford.PLY.Name(text))
    }

    fileprivate static func document(_ encoding: Stanford.PLY.Encoding) throws -> Stanford.PLY {
        Stanford.PLY(
            encoding: encoding,
            comments: [try #require(Stanford.PLY.Line("a first remark")), try #require(Stanford.PLY.Line(""))],
            information: [try #require(Stanford.PLY.Line("scanned = 3"))],
            elements: [
                try Stanford.PLY.Element(
                    try name("sample"),
                    count: 3,
                    properties: [
                        Stanford.PLY.Property(try name("a"), .scalar(.char([.min, 0, .max]))),
                        Stanford.PLY.Property(try name("b"), .scalar(.uchar([.min, 1, .max]))),
                        Stanford.PLY.Property(try name("c"), .scalar(.short([.min, 0x0102, .max]))),
                        Stanford.PLY.Property(
                            try name("d"),
                            .list(try Stanford.PLY.Lists(lengths: .ushort([2, 0, 1]), values: .double([0.1, -0.0, .leastNonzeroMagnitude])))
                        ),
                        Stanford.PLY.Property(try name("e"), .scalar(.ushort([.min, 0x0102, .max]))),
                        Stanford.PLY.Property(try name("f"), .scalar(.int([.min, 0x0102_0304, .max]))),
                        Stanford.PLY.Property(try name("g"), .scalar(.uint([.min, 0x0102_0304, .max]))),
                        Stanford.PLY.Property(
                            try name("h"),
                            .scalar(.float([.infinity, 0.1, -.greatestFiniteMagnitude]))
                        ),
                    ]
                ),
                try Stanford.PLY.Element(try name("empty"), count: 0, properties: []),
            ]
        )
    }

    fileprivate static func header(_ format: String, _ lines: String...) -> String {
        (["ply", "format \(format) 1.0"] + lines + ["end_header", ""]).joined(separator: "\n")
    }

    fileprivate static func failure(_ bytes: [Byte]) -> Stanford.PLY.Error? {
        do throws(Stanford.PLY.Error) {
            _ = try Stanford.PLY.parse(bytes)
            return nil
        } catch {
            return error
        }
    }
}

extension `Stanford.PLY Tests` {
    @Test(arguments: Stanford.PLY.Encoding.allCases)
    func `Every type of value comes back in every encoding`(_ encoding: Stanford.PLY.Encoding) throws {
        let document = try Self.document(encoding)
        #expect(try Stanford.PLY.parse(document.serialize()) == document)
    }

    @Test
    func `The text form is written line by line`() throws {
        let document = Stanford.PLY(
            encoding: .ascii,
            comments: [try #require(Stanford.PLY.Line("two points"))],
            elements: [
                try Stanford.PLY.Element(
                    .vertex,
                    count: 2,
                    properties: [
                        Stanford.PLY.Property(.x, .scalar(.float([1.5, -2]))),
                        Stanford.PLY.Property(
                            try Self.name("near"),
                            .list(try Stanford.PLY.Lists(lengths: .uchar([0, 2]), values: .int([7, -8])))
                        ),
                    ]
                )
            ]
        )
        let text = """
            ply
            format ascii 1.0
            comment two points
            element vertex 2
            property float x
            property list uchar int near
            end_header
            1.5 0
            -2.0 2 7 -8

            """
        #expect(document.serialize() == Self.bytes(text))
    }

    @Test(arguments: [
        (Stanford.PLY.Encoding.binaryLittleEndian, [2, 1, 2, 4, 3] as [UInt8]),
        (Stanford.PLY.Encoding.binaryBigEndian, [1, 2, 2, 3, 4] as [UInt8]),
    ])
    func `The binary forms differ in byte order alone`(_ encoding: Stanford.PLY.Encoding, _ body: [UInt8]) throws {
        let document = Stanford.PLY(
            encoding: encoding,
            elements: [
                try Stanford.PLY.Element(
                    .vertex,
                    count: 1,
                    properties: [
                        Stanford.PLY.Property(.x, .scalar(.short([0x0102]))),
                        Stanford.PLY.Property(.y, .scalar(.uchar([2]))),
                        Stanford.PLY.Property(.z, .scalar(.ushort([0x0304]))),
                    ]
                )
            ]
        )
        #expect(document.serialize().suffix(5).map(\.bitPattern) == body)
    }

    @Test
    func `Elements keep an unusual order and an unknown element is kept`() throws {
        let text = Self.header(
            "ascii",
            "element face 1",
            "property list uchar int vertex_indices",
            "element spring 2",
            "property double stiffness",
            "property list uchar uint ends",
            "element vertex 1",
            "property float x"
        )
        let document = try Stanford.PLY.parse(Self.bytes(text + "3 0 0 0\n0.5 2 0 1\n2 0\n9\n"))
        #expect(document.elements.map(\.name.text) == ["face", "spring", "vertex"])
        let spring = try #require(document[try Self.name("spring")])
        #expect(spring[try Self.name("stiffness")] == .scalar(.double([0.5, 2])))
        #expect(
            spring[try Self.name("ends")]
                == .list(try Stanford.PLY.Lists(lengths: .uchar([2, 0]), values: .uint([0, 1])))
        )
        #expect(document[.vertex]?[.x] == .scalar(.float([9])))
        #expect(try Stanford.PLY.parse(document.serialize()) == document)
    }

    @Test(arguments: Stanford.PLY.Encoding.allCases)
    func `Lists of length zero come back, also when every list is empty`(_ encoding: Stanford.PLY.Encoding) throws {
        let lists = try Stanford.PLY.Lists(lengths: .int([0, 0, 0]), values: .float([]))
        let document = Stanford.PLY(
            encoding: encoding,
            elements: [
                try Stanford.PLY.Element(
                    .face,
                    count: 3,
                    properties: [Stanford.PLY.Property(.vertexIndices, .list(lists))]
                )
            ]
        )
        #expect(lists.ranges == [0..<0, 0..<0, 0..<0])
        #expect(try Stanford.PLY.parse(document.serialize()) == document)
    }

    @Test(arguments: Stanford.PLY.Encoding.allCases)
    func `A file cut short before its last value is whole is refused`(_ encoding: Stanford.PLY.Encoding) throws {
        let bytes = try Self.document(encoding).serialize()
        let last = encoding == .ascii ? "-3.4028235e+38".utf8.count : 0
        for count in 0..<(bytes.count - last) {
            #expect(Self.failure(Array(bytes.prefix(count))) != nil)
        }
    }

    @Test
    func `A count the file cannot hold is refused before memory is taken`() {
        let vertices = Self.header("binary_little_endian", "element vertex \(Int.max)", "property double x")
        #expect(Self.failure(Self.bytes(vertices)) == .truncated)
        let faces = Self.header("ascii", "element face 1", "property list uint int vertex_indices")
        #expect(Self.failure(Self.bytes(faces + "4294967295 1")) == .truncated)
    }

    @Test
    func `An element without properties keeps its count`() throws {
        let document = try Stanford.PLY.parse(Self.bytes(Self.header("ascii", "element marker \(Int.max)")))
        #expect(document.elements.first?.count == Cardinal(UInt(Int.max)))
        #expect(try Stanford.PLY.parse(document.serialize()) == document)
    }
}

extension `Stanford.PLY Tests` {
    @Test(arguments: ["\n", "\r", "\r\n"])
    func `The header ends its lines as the first line does`(_ ending: String) throws {
        let lines = [
            "ply", "comment  kept  as is ", "format binary_big_endian 1.0", "element vertex 1", "property uchar x",
            "end_header", "",
        ]
        let bytes = Self.bytes(lines.joined(separator: ending)) + [Byte(bitPattern: 0x0A)]
        let document = try Stanford.PLY.parse(bytes)
        #expect(document.comments.map(\.description) == [" kept  as is "])
        #expect(document[.vertex]?[.x] == .scalar(.uchar([0x0A])))
    }

    @Test
    func `A remark starts after the first blank behind its keyword`() throws {
        let text = Self.header("ascii", " comment one", "\tobj_info\t two")
        let document = try Stanford.PLY.parse(Self.bytes(text))
        #expect(document.comments.map(\.description) == ["one"])
        #expect(document.information.map(\.description) == [" two"])
    }

    @Test
    func `The names of types by their width are read as the names of the format`() throws {
        let names = ["int8", "uint8", "int16", "uint16", "int32", "uint32", "float32", "float64"]
        for (name, scalar) in zip(names, Stanford.PLY.Scalar.allCases) {
            let document = try Stanford.PLY.parse(
                Self.bytes(Self.header("ascii", "element vertex 1", "property \(name) x") + "1")
            )
            guard case .scalar(let values) = document[.vertex]?[.x] else {
                Issue.record("No values for \(name)")
                continue
            }
            #expect(values.scalar == scalar)
        }
    }

    @Test
    func `What is not a number stays so in text`() throws {
        let head = Self.header("ascii", "element vertex 2", "property float x")
        let document = try Stanford.PLY.parse(Self.bytes(head + "nan\n-inf\n"))
        guard case .scalar(.float(let values)) = document[.vertex]?[.x] else {
            Issue.record("No values")
            return
        }
        #expect(values[0].isNaN)
        #expect(values[1] == -.infinity)
        #expect(document.serialize() == Self.bytes(head + "nan\n-inf\n"))
    }

    @Test(arguments: [
        ("plx\n", Stanford.PLY.Error.signature),
        ("ply 1\n", .signature),
        ("ply\r\nformat ascii 1.0\rend_header\r\n", .header),
        ("ply\rformat ascii 1.0\rcomment two\nlines\rend_header\r", .header),
        ("ply\nformat ascii 1.0\nend_header now\n", .header),
        ("ply\nend_header\n", .format),
        ("ply\nformat text 1.0\nend_header\n", .format),
        ("ply\nformat ascii 1.0\nformat ascii 1.0\nend_header\n", .format),
        ("ply\nformat ascii 2.0\nend_header\n", .version),
        ("ply\nformat ascii 1.0\nproperty float x\nend_header\n", .header),
        ("ply\nformat ascii 1.0\nelement vertex -1\nend_header\n", .header),
        ("ply\nformat ascii 1.0\nelement vertex 1\nproperty half x\nend_header\n", .header),
        ("ply\nformat ascii 1.0\nelement face 1\nproperty list float int x\nend_header\n", .header),
        ("ply\nformat ascii 1.0\nmaterial 3\nend_header\n", .header),
        ("ply\nformat ascii 1.0\nelement vertex 1\nproperty uchar x\nend_header\n256\n", .value),
        ("ply\nformat ascii 1.0\nelement vertex 1\nproperty float x\nend_header\none\n", .value),
        ("ply\nformat ascii 1.0\nelement vertex 1\nproperty double x\nend_header\none\n", .value),
        ("ply\nformat ascii 1.0\nelement face 0\nproperty list double int x\nend_header\n", .header),
        ("ply\nformat ascii 1.0\nelement face 1\nproperty list short int x\nend_header\n-1\n", .value),
        ("ply\nformat ascii 1.0\nelement face 1\nproperty list char int x\nend_header\n-1\n", .value),
        ("ply\nformat ascii 1.0\nelement vertex 1\nproperty uchar x\nend_header\n1 2\n", .excess),
    ])
    func `A malformed file is refused with its reason`(_ text: String, _ error: Stanford.PLY.Error) {
        #expect(Self.failure(Self.bytes(text)) == error)
    }

    @Test
    func `A document that could not be written cannot be made`() throws {
        #expect(Stanford.PLY.Name("") == nil)
        #expect(Stanford.PLY.Name("two words") == nil)
        #expect(Stanford.PLY.Line("two\nlines") == nil)
        #expect(throws: Stanford.PLY.Error.length) {
            try Stanford.PLY.Element(.vertex, count: 2, properties: [Stanford.PLY.Property(.x, .scalar(.float([1])))])
        }
        #expect(throws: Stanford.PLY.Error.length) {
            try Stanford.PLY.Lists(lengths: .uchar([1, 2]), values: .int([1, 2]))
        }
        #expect(throws: Stanford.PLY.Error.length) {
            try Stanford.PLY.Lists(lengths: .float([1]), values: .int([1]))
        }
        #expect(throws: Stanford.PLY.Error.length) {
            try Stanford.PLY.Lists(lengths: .char([-1, 2]), values: .int([1]))
        }
        #expect(throws: Stanford.PLY.Error.length) {
            try Stanford.PLY.Lists(lengths: .double([]), values: .int([]))
        }
        #expect(throws: Stanford.PLY.Error.length) {
            try Stanford.PLY.Lists(lengths: .uchar([1]), values: .int([1, 2]))
        }
    }
}

extension `Stanford.PLY Tests` {
    fileprivate static func second() -> () -> Bool {
        var asked = 0
        return {
            asked += 1
            return asked == 2
        }
    }

    @Test
    func `The caller chooses how a text writes its doubles`() throws {
        let document = Stanford.PLY(
            encoding: .ascii,
            elements: [
                try Stanford.PLY.Element(
                    .vertex,
                    count: 2,
                    properties: [
                        Stanford.PLY.Property(.x, .scalar(.double([1, 0.5]))),
                        Stanford.PLY.Property(.y, .scalar(.uchar([7, 8]))),
                    ]
                )
            ]
        )
        let header = Self.header("ascii", "element vertex 2", "property double x", "property uchar y")
        #expect(document.serialize() == Self.bytes(header + "1.0 7\n0.5 8\n"))
        let compact = try document.serialize { Int(exactly: $0).map(String.init) ?? "\($0)" }
        #expect(compact == Self.bytes(header + "1 7\n0.5 8\n"))
    }

    @Test(arguments: Stanford.PLY.Encoding.allCases)
    func `Reading and writing stop when they are cancelled`(_ encoding: Stanford.PLY.Encoding) throws {
        let document = Stanford.PLY(
            encoding: encoding,
            elements: [
                try Stanford.PLY.Element(
                    .vertex,
                    count: 2000,
                    properties: [Stanford.PLY.Property(.x, .scalar(.double(Array(repeating: 1, count: 2000))))]
                )
            ]
        )
        #expect(throws: Stanford.PLY.Error.cancelled) {
            try Stanford.PLY.parse(document.serialize(), isCancelled: Self.second())
        }
        #expect(throws: Stanford.PLY.Error.cancelled) {
            try document.serialize(isCancelled: Self.second()) { "\($0)" }
        }
    }
}

extension `Stanford.PLY Tests` {
    @Test(arguments: Stanford.PLY.Encoding.allCases)
    func `Reading stops between two properties when it is cancelled`(_ encoding: Stanford.PLY.Encoding) throws {
        let values = Stanford.PLY.Values.uchar([1])
        let document = Stanford.PLY(
            encoding: encoding,
            elements: [
                try Stanford.PLY.Element(
                    .vertex,
                    count: 1,
                    properties: [Stanford.PLY.Property(.x, .scalar(values)), Stanford.PLY.Property(.y, .scalar(values))]
                )
            ]
        )
        var asked = 0
        #expect(throws: Stanford.PLY.Error.cancelled) {
            try Stanford.PLY.parse(document.serialize()) {
                asked += 1
                return asked == 3
            }
        }
    }

    @Test
    func `Reading and writing ask once in many rows whether they are cancelled`() throws {
        let document = Stanford.PLY(
            encoding: .binaryLittleEndian,
            elements: [
                try Stanford.PLY.Element(
                    .vertex,
                    count: 2000,
                    properties: [Stanford.PLY.Property(.x, .scalar(.uchar(Array(repeating: 1, count: 2000))))]
                )
            ]
        )
        var asked = 0
        let isCancelled = {
            asked += 1
            return false
        }
        let bytes = try document.serialize(isCancelled: isCancelled, double: { "\($0)" })
        #expect((2...20).contains(asked))
        asked = 0
        #expect(try Stanford.PLY.parse(bytes, isCancelled: isCancelled) == document)
        #expect((2...20).contains(asked))
    }

    @Test
    func `Writing a document larger than memory can be cancelled`() throws {
        let count = 1 << 20
        let column = Stanford.PLY.Property(.x, .scalar(.double(Array(repeating: 1, count: count))))
        let element = try Stanford.PLY.Element(
            .vertex,
            count: Cardinal(UInt(count)),
            properties: Array(repeating: column, count: 1 << 6)
        )
        let document = Stanford.PLY(encoding: .ascii, elements: Array(repeating: element, count: 1 << 10))
        #expect(throws: Stanford.PLY.Error.cancelled) {
            try document.serialize(isCancelled: { true }, double: { "\($0)" })
        }
    }
}

extension `Stanford.PLY Tests` {
    @Test(arguments: [
        Stanford.PLY.Values.char([0, 2]), .uchar([0, 2]), .short([0, 2]), .ushort([0, 2]),
        .int([0, 2]), .uint([0, 2]), .float([0, 2]), .double([0, 2]),
    ])
    func `Values of every type are counted and converted`(_ values: Stanford.PLY.Values) {
        #expect(values.count == 2)
        #expect(values.converted(to: Double.self) == [0, 2])
    }

    @Test(arguments: [
        Stanford.PLY.Values.char([0, 2]), .uchar([0, 2]), .short([0, 2]),
        .ushort([0, 2]), .int([0, 2]), .uint([0, 2]),
    ])
    func `Lengths of every whole type split the values into lists`(_ lengths: Stanford.PLY.Values) throws {
        let lists = try Stanford.PLY.Lists(lengths: lengths, values: .uchar([7, 8]))
        #expect(lists.ranges == [0..<0, 0..<2])
    }

    @Test(arguments: [
        Stanford.PLY.Values.char([0, 2]), .uchar([0, 2]), .short([0, 2]),
        .ushort([0, 2]), .int([0, 2]), .uint([0, 2]),
    ])
    func `Whole values are positions`(_ values: Stanford.PLY.Values) {
        #expect(values.ordinals == [0, 2])
    }

    @Test(arguments: [Stanford.PLY.Values.int([0, -1]), .float([0]), .double([0])])
    func `Negative values and fractions are no positions`(_ values: Stanford.PLY.Values) {
        #expect(values.ordinals == nil)
    }

    @Test(arguments: [Stanford.PLY.Values.char([-1]), .short([-1]), .int([-1])])
    func `A negative length is refused`(_ lengths: Stanford.PLY.Values) {
        #expect(throws: Stanford.PLY.Error.length) {
            try Stanford.PLY.Lists(lengths: lengths, values: .uchar([]))
        }
    }

    @Test
    func `A name describes itself by its text`() {
        #expect(Stanford.PLY.Name.vertexIndices.description == "vertex_indices")
    }
}
