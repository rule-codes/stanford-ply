public import Cardinal
public import Ordinal

extension Stanford.PLY {
    @frozen public enum Values: Hashable, Sendable {
        case char([Int8])
        case uchar([UInt8])
        case short([Int16])
        case ushort([UInt16])
        case int([Int32])
        case uint([UInt32])
        case float([Float])
        case double([Double])
    }
}

extension Stanford.PLY.Values {
    public var scalar: Stanford.PLY.Scalar {
        switch self {
        case .char: .char
        case .uchar: .uchar
        case .short: .short
        case .ushort: .ushort
        case .int: .int
        case .uint: .uint
        case .float: .float
        case .double: .double
        }
    }

    public var count: Cardinal { Cardinal(UInt(size)) }

    internal var size: Int {
        switch self {
        case .char(let values): values.count
        case .uchar(let values): values.count
        case .short(let values): values.count
        case .ushort(let values): values.count
        case .int(let values): values.count
        case .uint(let values): values.count
        case .float(let values): values.count
        case .double(let values): values.count
        }
    }

    internal func length(at index: Int) -> Int? {
        switch self {
        case .char(let values): Int(exactly: values[index]).flatMap { $0 >= 0 ? $0 : nil }
        case .uchar(let values): Int(values[index])
        case .short(let values): Int(exactly: values[index]).flatMap { $0 >= 0 ? $0 : nil }
        case .ushort(let values): Int(values[index])
        case .int(let values): Int(exactly: values[index]).flatMap { $0 >= 0 ? $0 : nil }
        case .uint(let values): Int(exactly: values[index])
        case .float, .double: nil
        }
    }

    @inlinable
    public func converted<Number: BinaryFloatingPoint>(to number: Number.Type = Number.self) -> [Number] {
        switch self {
        case .char(let values): values.map { Number($0) }
        case .uchar(let values): values.map { Number($0) }
        case .short(let values): values.map { Number($0) }
        case .ushort(let values): values.map { Number($0) }
        case .int(let values): values.map { Number($0) }
        case .uint(let values): values.map { Number($0) }
        case .float(let values): values.map { Number($0) }
        case .double(let values): values.map { Number($0) }
        }
    }

    public var ordinals: [Ordinal]? {
        switch self {
        case .char(let values): Self.ordinals(values)
        case .uchar(let values): Self.ordinals(values)
        case .short(let values): Self.ordinals(values)
        case .ushort(let values): Self.ordinals(values)
        case .int(let values): Self.ordinals(values)
        case .uint(let values): Self.ordinals(values)
        case .float, .double: nil
        }
    }

    private static func ordinals<Number: FixedWidthInteger>(_ values: [Number]) -> [Ordinal]? {
        var ordinals: [Ordinal] = []
        ordinals.reserveCapacity(values.count)
        for value in values {
            guard let position = UInt(exactly: value) else { return nil }
            ordinals.append(Ordinal(position))
        }
        return ordinals
    }
}
