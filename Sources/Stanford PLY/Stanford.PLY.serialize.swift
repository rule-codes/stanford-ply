internal import Binary
public import Byte

extension Stanford.PLY {
    public func serialize() -> [Byte] {
        var output: [Byte] = []
        serialize(into: &output)
        return output
    }

    public func serialize<Output>(
        into output: inout Output
    ) where Output: RangeReplaceableCollection, Output.Element == Byte {
        Self.append("ply\nformat \(encoding.rawValue) 1.0\n", to: &output)
        Self.append(comments, after: "comment", to: &output)
        Self.append(information, after: "obj_info", to: &output)
        for element in elements { Self.append(header: element, to: &output) }
        Self.append("end_header\n", to: &output)
        for element in elements { append(body: element, to: &output) }
    }
}

extension Stanford.PLY {
    private static func append<Output>(
        _ text: String,
        to output: inout Output
    ) where Output: RangeReplaceableCollection, Output.Element == Byte {
        output.append(contentsOf: text.utf8.lazy.map(Byte.init(bitPattern:)))
    }

    private static func append<Output>(
        _ lines: [Line],
        after keyword: String,
        to output: inout Output
    ) where Output: RangeReplaceableCollection, Output.Element == Byte {
        for line in lines {
            append(line.bytes.isEmpty ? keyword : keyword + " ", to: &output)
            output.append(contentsOf: line.bytes)
            append("\n", to: &output)
        }
    }

    private static func append<Output>(
        header element: Element,
        to output: inout Output
    ) where Output: RangeReplaceableCollection, Output.Element == Byte {
        append("element \(element.name.text) \(element.count)\n", to: &output)
        for property in element.properties {
            let type =
                switch property.column {
                case .scalar(let values): values.scalar.rawValue
                case .list(let lists): "list \(lists.lengths.scalar.rawValue) \(lists.values.scalar.rawValue)"
                }
            append("property \(type) \(property.name.text)\n", to: &output)
        }
    }

    private func append<Output>(
        body element: Element,
        to output: inout Output
    ) where Output: RangeReplaceableCollection, Output.Element == Byte {
        guard let first = element.properties.first else { return }
        let ranges = element.properties.map { property -> [Range<Int>] in
            guard case .list(let lists) = property.column else { return [] }
            return lists.ranges
        }
        var line: [Byte] = []
        for row in 0..<first.column.size {
            line.removeAll(keepingCapacity: true)
            for (property, ranges) in zip(element.properties, ranges) {
                switch property.column {
                case .scalar(let values): append(values, at: row, to: &line)

                case .list(let lists):
                    append(lists.lengths, at: row, to: &line)
                    for item in ranges[row] { append(lists.values, at: item, to: &line) }
                }
            }
            if encoding == .ascii {
                line.removeLast()
                Self.append("\n", to: &line)
            }
            output.append(contentsOf: line)
        }
    }

    private func append(
        _ values: Values,
        at index: Int,
        to output: inout [Byte]
    ) {
        switch values {
        case .char(let values): append(values[index], to: &output)
        case .uchar(let values): append(values[index], to: &output)
        case .short(let values): append(values[index], to: &output)
        case .ushort(let values): append(values[index], to: &output)
        case .int(let values): append(values[index], to: &output)
        case .uint(let values): append(values[index], to: &output)

        case .float(let values):
            if encoding == .ascii {
                Self.append(Self.text(values[index]), to: &output)
            } else {
                append(values[index].bitPattern, to: &output)
            }

        case .double(let values):
            if encoding == .ascii {
                Self.append(Self.text(values[index]), to: &output)
            } else {
                append(values[index].bitPattern, to: &output)
            }
        }
    }

    private func append<Number: FixedWidthInteger>(
        _ number: Number,
        to output: inout [Byte]
    ) {
        switch encoding {
        case .ascii: Self.append("\(number) ", to: &output)
        case .binaryLittleEndian: number.bytes(into: &output, endianness: .little)
        case .binaryBigEndian: number.bytes(into: &output, endianness: .big)
        }
    }

    private static func text<Number: BinaryFloatingPoint & LosslessStringConvertible>(_ number: Number) -> String {
        number.isNaN ? "nan " : "\(number) "
    }
}
