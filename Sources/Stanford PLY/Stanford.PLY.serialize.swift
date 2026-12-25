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
        write(to: &output, double: Self.text) {}
    }

    public func serialize(
        isCancelled: () -> Bool = { false },
        double: (Double) -> String
    ) throws(Error) -> [Byte] {
        var output: [Byte] = []
        try write(to: &output, double: double) { () throws(Error) in
            if isCancelled() { throw .cancelled }
        }
        return output
    }

    internal static var pace: Int { 512 }

    private func write<Output, Failure: Swift::Error>(
        to output: inout Output,
        double: (Double) -> String,
        pause: () throws(Failure) -> Void
    ) throws(Failure) where Output: RangeReplaceableCollection, Output.Element == Byte {
        Self.append("ply\nformat \(encoding.rawValue) 1.0\n", to: &output)
        Self.append(comments, after: "comment", to: &output)
        Self.append(information, after: "obj_info", to: &output)
        for element in elements { Self.append(header: element, to: &output) }
        Self.append("end_header\n", to: &output)
        for element in elements { try append(body: element, to: &output, double: double, pause: pause) }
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

    private func append<Output, Failure: Swift::Error>(
        body element: Element,
        to output: inout Output,
        double: (Double) -> String,
        pause: () throws(Failure) -> Void
    ) throws(Failure) where Output: RangeReplaceableCollection, Output.Element == Byte {
        guard let first = element.properties.first else { return }
        let ranges = element.properties.map { property -> [Range<Int>] in
            guard case .list(let lists) = property.column else { return [] }
            return lists.ranges
        }
        var line: [Byte] = []
        var text = ""
        for row in 0..<first.column.size {
            if row.isMultiple(of: Self.pace) {
                try pause()
                output.append(contentsOf: Array(utf8: text))
                text = ""
            }
            line.removeAll(keepingCapacity: true)
            var separator = ""
            func append(_ values: Values, at index: Int) {
                guard encoding == .ascii else { return self.append(values, at: index, to: &line) }
                text += separator
                text += Self.word(values, at: index, double: double)
                separator = " "
            }
            for (property, ranges) in zip(element.properties, ranges) {
                switch property.column {
                case .scalar(let values): append(values, at: row)

                case .list(let lists):
                    append(lists.lengths, at: row)
                    for item in ranges[row] { append(lists.values, at: item) }
                }
            }
            if encoding == .ascii {
                text += "\n"
            } else {
                output.append(contentsOf: line)
            }
        }
        output.append(contentsOf: Array(utf8: text))
    }

    private static func word(_ values: Values, at index: Int, double: (Double) -> String) -> String {
        switch values {
        case .char(let values): String(values[index])
        case .uchar(let values): String(values[index])
        case .short(let values): String(values[index])
        case .ushort(let values): String(values[index])
        case .int(let values): String(values[index])
        case .uint(let values): String(values[index])
        case .float(let values): text(values[index])
        case .double(let values): double(values[index])
        }
    }

    private func append(_ values: Values, at index: Int, to output: inout [Byte]) {
        switch values {
        case .char(let values): append(values[index], to: &output)
        case .uchar(let values): append(values[index], to: &output)
        case .short(let values): append(values[index], to: &output)
        case .ushort(let values): append(values[index], to: &output)
        case .int(let values): append(values[index], to: &output)
        case .uint(let values): append(values[index], to: &output)
        case .float(let values): append(values[index].bitPattern, to: &output)
        case .double(let values): append(values[index].bitPattern, to: &output)
        }
    }

    private func append<Number: FixedWidthInteger>(_ number: Number, to output: inout [Byte]) {
        number.bytes(into: &output, endianness: encoding == .binaryBigEndian ? .big : .little)
    }

    private static func text<Number: BinaryFloatingPoint & LosslessStringConvertible>(_ number: Number) -> String {
        number.isNaN ? "nan" : "\(number)"
    }
}
