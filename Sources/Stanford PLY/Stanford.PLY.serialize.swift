internal import Binary
public import Byte

extension Stanford.PLY {
    public func serialize() -> [Byte] {
        var output: [Byte] = []
        output.reserveCapacity(capacity)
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
        output.reserveCapacity(capacity)
        try write(to: &output, double: double) { () throws(Error) in
            if isCancelled() { throw .cancelled }
        }
        return output
    }

    internal static var pace: Int { 512 }

    private var capacity: Int {
        var capacity = 64.0
        for line in comments { capacity += Double(line.bytes.count) + 10 }
        for line in information { capacity += Double(line.bytes.count) + 10 }
        for element in elements {
            capacity += Double(element.name.text.utf8.count) + 32
            for property in element.properties {
                capacity += Double(property.name.text.utf8.count) + 32
                switch property.column {
                case .scalar(let values): capacity += Double(values.indices.count) * width(of: values.scalar)

                case .list(let lists):
                    capacity += Double(lists.lengths.indices.count) * width(of: lists.lengths.scalar)
                    capacity += Double(lists.values.indices.count) * width(of: lists.values.scalar)
                }
            }
        }
        return Int(min(capacity, 268_435_456))
    }

    private func width(of scalar: Scalar) -> Double {
        guard encoding == .ascii else { return Double(scalar.size) }
        return switch scalar {
        case .char, .uchar: 5
        case .short, .ushort: 7
        case .int, .uint: 12
        case .float: 16
        case .double: 25
        }
    }

    private func write<Output, Failure: Swift::Error>(
        to output: inout Output,
        double: (Double) -> String,
        pause: () throws(Failure) -> Void
    ) throws(Failure) where Output: RangeReplaceableCollection, Output.Element == Byte {
        output.append(utf8: "ply\nformat ")
        output.append(utf8: encoding.rawValue)
        output.append(utf8: " 1.0\n")
        Self.append(comments, after: "comment", to: &output)
        Self.append(information, after: "obj_info", to: &output)
        for element in elements { Self.append(header: element, to: &output) }
        output.append(utf8: "end_header\n")
        for element in elements { try append(body: element, to: &output, double: double, pause: pause) }
    }
}

extension Stanford.PLY {
    private static func append<Output>(
        _ lines: [Line],
        after keyword: String,
        to output: inout Output
    ) where Output: RangeReplaceableCollection, Output.Element == Byte {
        for line in lines {
            output.append(utf8: line.bytes.isEmpty ? keyword : keyword + " ")
            output.append(contentsOf: line.bytes)
            output.append(utf8: "\n")
        }
    }

    private static func append<Output>(
        header element: Element,
        to output: inout Output
    ) where Output: RangeReplaceableCollection, Output.Element == Byte {
        output.append(utf8: "element ")
        output.append(utf8: element.name.text)
        output.append(utf8: " ")
        output.append(utf8: "\(element.count)")
        output.append(utf8: "\n")
        for property in element.properties {
            output.append(utf8: "property ")
            switch property.column {
            case .scalar(let values): output.append(utf8: values.scalar.rawValue)

            case .list(let lists):
                output.append(utf8: "list ")
                output.append(utf8: lists.lengths.scalar.rawValue)
                output.append(utf8: " ")
                output.append(utf8: lists.values.scalar.rawValue)
            }
            output.append(utf8: " ")
            output.append(utf8: property.name.text)
            output.append(utf8: "\n")
        }
    }

    private func append<Output, Failure: Swift::Error>(
        body element: Element,
        to output: inout Output,
        double: (Double) -> String,
        pause: () throws(Failure) -> Void
    ) throws(Failure) where Output: RangeReplaceableCollection, Output.Element == Byte {
        guard let first = element.properties.first else { return }
        let listed = element.properties.contains { if case .list = $0.column { true } else { false } }
        var ends = [Int](repeating: 0, count: listed ? element.properties.count : 0)
        var line: [Byte] = []
        for row in first.column.indices {
            if row.isMultiple(of: Self.pace) { try pause() }
            line.removeAll(keepingCapacity: true)
            var separator = ""
            func append(_ values: Values, at index: Int) {
                guard encoding == .ascii else { return self.append(values, at: index, to: &line) }
                line.append(utf8: separator)
                line.append(utf8: Self.word(values, at: index, double: double))
                separator = " "
            }
            for (index, property) in element.properties.enumerated() {
                switch property.column {
                case .scalar(let values): append(values, at: row)

                case .list(let lists):
                    append(lists.lengths, at: row)
                    let range = lists.lengths.range(at: row, from: ends[index])
                    ends[index] = range.upperBound
                    for item in range { append(lists.values, at: item) }
                }
            }
            if encoding == .ascii { line.append(utf8: "\n") }
            output.append(contentsOf: line)
        }
    }

    private static func word(_ values: Values, at index: Int, double: (Double) -> String) -> String {
        switch values {
        case .char(let values): String(Values.item(values, at: index))
        case .uchar(let values): String(Values.item(values, at: index))
        case .short(let values): String(Values.item(values, at: index))
        case .ushort(let values): String(Values.item(values, at: index))
        case .int(let values): String(Values.item(values, at: index))
        case .uint(let values): String(Values.item(values, at: index))
        case .float(let values): text(Values.item(values, at: index))
        case .double(let values): double(Values.item(values, at: index))
        }
    }

    private func append(_ values: Values, at index: Int, to output: inout [Byte]) {
        switch values {
        case .char(let values): append(Values.item(values, at: index), to: &output)
        case .uchar(let values): append(Values.item(values, at: index), to: &output)
        case .short(let values): append(Values.item(values, at: index), to: &output)
        case .ushort(let values): append(Values.item(values, at: index), to: &output)
        case .int(let values): append(Values.item(values, at: index), to: &output)
        case .uint(let values): append(Values.item(values, at: index), to: &output)
        case .float(let values): append(Values.item(values, at: index).bitPattern, to: &output)
        case .double(let values): append(Values.item(values, at: index).bitPattern, to: &output)
        }
    }

    private func append<Number: FixedWidthInteger>(_ number: Number, to output: inout [Byte]) {
        number.bytes(into: &output, endianness: encoding == .binaryBigEndian ? .big : .little)
    }

    private static func text<Number: BinaryFloatingPoint & LosslessStringConvertible>(_ number: Number) -> String {
        number.isNaN ? "nan" : "\(number)"
    }
}
