public import Cardinal
public import Ordinal

extension Stanford.PLY {
    @frozen public enum Values: Hashable {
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

    public var count: Cardinal { Cardinal(UInt(bitPattern: indices.count)) }

    internal var indices: Range<Int> {
        switch self {
        case .char(let values): values.indices
        case .uchar(let values): values.indices
        case .short(let values): values.indices
        case .ushort(let values): values.indices
        case .int(let values): values.indices
        case .uint(let values): values.indices
        case .float(let values): values.indices
        case .double(let values): values.indices
        }
    }

    internal static func item<Number>(_ values: [Number], at index: Int) -> Number { values[index] }

    internal func length(at index: Int) -> UInt? {
        switch self {
        case .char(let values): UInt(exactly: Self.item(values, at: index))
        case .uchar(let values): UInt(exactly: Self.item(values, at: index))
        case .short(let values): UInt(exactly: Self.item(values, at: index))
        case .ushort(let values): UInt(exactly: Self.item(values, at: index))
        case .int(let values): UInt(exactly: Self.item(values, at: index))
        case .uint(let values): UInt(exactly: Self.item(values, at: index))
        case .float, .double: nil
        }
    }

    internal func range(at index: Int, from start: Int) -> Range<Int> {
        var end = start
        if let length = length(at: index) { end &+= Int(bitPattern: length) }
        return start..<end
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
