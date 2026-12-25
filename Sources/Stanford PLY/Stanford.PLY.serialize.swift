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
        var capacity = 64
        for line in comments { capacity += line.bytes.count + 10 }
        for line in information { capacity += line.bytes.count + 10 }
        for element in elements {
            capacity += element.name.text.utf8.count + 32
            for property in element.properties {
                capacity += property.name.text.utf8.count + 32
                switch property.column {
                case .scalar(let values): capacity += values.size * width(of: values.scalar)

                case .list(let lists):
                    capacity += lists.lengths.size * width(of: lists.lengths.scalar)
                    capacity += lists.values.size * width(of: lists.values.scalar)
                }
            }
        }
        return capacity
    }

    private func width(of scalar: Scalar) -> Int {
        guard encoding == .ascii else { return scalar.size }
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
        Self.append("ply\nformat ", to: &output)
        Self.append(encoding.rawValue, to: &output)
        Self.append(" 1.0\n", to: &output)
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
        append("element ", to: &output)
        append(element.name.text, to: &output)
        append(" ", to: &output)
        append("\(element.count)", to: &output)
        append("\n", to: &output)
        for property in element.properties {
            append("property ", to: &output)
            switch property.column {
            case .scalar(let values): append(values.scalar.rawValue, to: &output)

            case .list(let lists):
                append("list ", to: &output)
                append(lists.lengths.scalar.rawValue, to: &output)
                append(" ", to: &output)
                append(lists.values.scalar.rawValue, to: &output)
            }
            append(" ", to: &output)
            append(property.name.text, to: &output)
            append("\n", to: &output)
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
        var text = ""
        for row in 0..<first.column.size {
            if row.isMultiple(of: Self.pace) {
                try pause()
                Self.append(text, to: &output)
                text.removeAll(keepingCapacity: true)
            }
            line.removeAll(keepingCapacity: true)
            var separator = ""
            func append(_ values: Values, at index: Int) {
                guard encoding == .ascii else { return self.append(values, at: index, to: &line) }
                text += separator
                text += Self.word(values, at: index, double: double)
                separator = " "
            }
            for (index, property) in element.properties.enumerated() {
                switch property.column {
                case .scalar(let values): append(values, at: row)

                case .list(let lists):
                    append(lists.lengths, at: row)
                    let start = ends[index]
                    ends[index] += lists.lengths.length(at: row) ?? 0
                    for item in start..<ends[index] { append(lists.values, at: item) }
                }
            }
            if encoding == .ascii {
                text += "\n"
            } else {
                output.append(contentsOf: line)
            }
        }
        Self.append(text, to: &output)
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
