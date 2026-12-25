internal import Binary
internal import Byte

extension Stanford.PLY {
    internal struct Body {
        private let bytes: [Byte]
        private let endianness: Binary.Endianness?
        private let words: [Range<Int>]
        private let limit: Int
        private var position: Int

        internal init(_ bytes: [Byte], from start: Int, encoding: Encoding) {
            self.bytes = bytes
            switch encoding {
            case .ascii:
                endianness = nil
                words = Self.words(of: bytes, from: start)
                position = 0
                limit = words.count

            case .binaryLittleEndian, .binaryBigEndian:
                endianness = encoding == .binaryLittleEndian ? .little : .big
                words = []
                position = start
                limit = bytes.count
            }
        }
    }
}

extension Stanford.PLY.Body {
    internal var isAtEnd: Bool { position == limit }

    internal mutating func element(
        _ declaration: Stanford.PLY.Declaration,
        isCancelled: () -> Bool
    ) throws(Stanford.PLY.Error) -> Stanford.PLY.Element {
        var starts = try rows(of: declaration, isCancelled: isCancelled)
        var properties: [Stanford.PLY.Property] = []
        properties.reserveCapacity(declaration.properties.count)
        for (name, length, scalar) in declaration.properties {
            guard !isCancelled() else { throw .cancelled }
            let width = width(of: scalar)
            guard let length else {
                properties.append(Stanford.PLY.Property(name, .scalar(try values(scalar, at: starts))))
                for row in starts.indices { starts[row] += width }
                continue
            }
            let lengths = try values(length, at: starts)
            guard let counts = lengths.ordinals else { throw .value }
            var items: [Int] = []
            for (row, count) in counts.enumerated() {
                let first = starts[row] + self.width(of: length)
                let length = Int(bitPattern: count)
                let end = first + length * width
                items.append(contentsOf: stride(from: first, to: end, by: width))
                starts[row] = end
            }
            let lists = try Stanford.PLY.Lists(lengths: lengths, values: try values(scalar, at: items))
            properties.append(Stanford.PLY.Property(name, .list(lists)))
        }
        return try Stanford.PLY.Element(
            declaration.name,
            count: Cardinal(UInt(declaration.count)),
            properties: properties
        )
    }

    private mutating func rows(
        of declaration: Stanford.PLY.Declaration,
        isCancelled: () -> Bool
    ) throws(Stanford.PLY.Error) -> [Int] {
        guard !declaration.properties.isEmpty else { return [] }
        let least = declaration.properties.reduce(0) { $0 + width(of: $1.length ?? $1.scalar) }
        guard declaration.count <= (limit - position) / least else { throw .truncated }
        var starts: [Int] = []
        starts.reserveCapacity(declaration.count)
        for row in 0..<declaration.count {
            if row.isMultiple(of: Stanford.PLY.pace), isCancelled() { throw .cancelled }
            starts.append(position)
            for (_, length, scalar) in declaration.properties {
                guard let length else {
                    try advance(by: 1, of: scalar)
                    continue
                }
                let start = position
                try advance(by: 1, of: length)
                try advance(by: try count(length, at: start), of: scalar)
            }
        }
        return starts
    }

    private mutating func advance(
        by count: Int,
        of scalar: Stanford.PLY.Scalar
    ) throws(Stanford.PLY.Error) {
        let width = width(of: scalar)
        guard count <= (limit - position) / width else { throw .truncated }
        position += count * width
    }

    private func width(of scalar: Stanford.PLY.Scalar) -> Int { endianness == nil ? 1 : scalar.size }

    private func count(_ scalar: Stanford.PLY.Scalar, at position: Int) throws(Stanford.PLY.Error) -> Int {
        let count: Int? =
            switch scalar {
            case .char: Int(exactly: try number(Int8.self, at: position))
            case .uchar: Int(exactly: try number(UInt8.self, at: position))
            case .short: Int(exactly: try number(Int16.self, at: position))
            case .ushort: Int(exactly: try number(UInt16.self, at: position))
            case .int: Int(exactly: try number(Int32.self, at: position))
            case .uint: Int(exactly: try number(UInt32.self, at: position))
            case .float, .double: nil
            }
        guard let count, count >= 0 else { throw .value }
        return count
    }

    private func values(
        _ scalar: Stanford.PLY.Scalar,
        at positions: [Int]
    ) throws(Stanford.PLY.Error) -> Stanford.PLY.Values {
        switch scalar {
        case .char: .char(try positions.map { position throws(Stanford.PLY.Error) in try number(Int8.self, at: position) })
        case .uchar: .uchar(try positions.map { position throws(Stanford.PLY.Error) in try number(UInt8.self, at: position) })
        case .short: .short(try positions.map { position throws(Stanford.PLY.Error) in try number(Int16.self, at: position) })
        case .ushort: .ushort(try positions.map { position throws(Stanford.PLY.Error) in try number(UInt16.self, at: position) })
        case .int: .int(try positions.map { position throws(Stanford.PLY.Error) in try number(Int32.self, at: position) })
        case .uint: .uint(try positions.map { position throws(Stanford.PLY.Error) in try number(UInt32.self, at: position) })
        case .float: .float(try positions.map { position throws(Stanford.PLY.Error) in try number(Float.self, at: position) })
        case .double: .double(try positions.map { position throws(Stanford.PLY.Error) in try number(Double.self, at: position) })
        }
    }

    private func number<Number: FixedWidthInteger>(
        _: Number.Type,
        at position: Int
    ) throws(Stanford.PLY.Error) -> Number {
        let number =
            if let endianness {
                Number(bytes: bytes[position..<(position + MemoryLayout<Number>.size)], endianness: endianness)
            } else {
                Number(word(at: position))
            }
        guard let number else { throw .value }
        return number
    }

    private func number(_: Float.Type, at position: Int) throws(Stanford.PLY.Error) -> Float {
        guard endianness == nil else { return Float(bitPattern: try number(UInt32.self, at: position)) }
        guard let number = Float(word(at: position)) else { throw .value }
        return number
    }

    private func number(_: Double.Type, at position: Int) throws(Stanford.PLY.Error) -> Double {
        guard endianness == nil else { return Double(bitPattern: try number(UInt64.self, at: position)) }
        guard let number = Double(word(at: position)) else { throw .value }
        return number
    }

    private func word(at position: Int) -> String {
        String(decoding: bytes[words[position]].lazy.map(\.bitPattern), as: UTF8.self)
    }

    private static func words(of bytes: [Byte], from start: Int) -> [Range<Int>] {
        var words: [Range<Int>] = []
        var first: Int?
        for index in start..<bytes.count {
            switch bytes[index].bitPattern {
            case 0x09, 0x0A, 0x0D, 0x20:
                if let begun = first { words.append(begun..<index) }
                first = nil

            default: first = first ?? index
            }
        }
        if let begun = first { words.append(begun..<bytes.count) }
        return words
    }
}
