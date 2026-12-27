extension Stanford.PLY.Scalar {
    internal enum Whole {
        case char
        case uchar
        case short
        case ushort
        case int
        case uint
    }
}

extension Stanford.PLY.Scalar.Whole {
    internal init?(_ scalar: Stanford.PLY.Scalar) {
        switch scalar {
        case .char: self = .char
        case .uchar: self = .uchar
        case .short: self = .short
        case .ushort: self = .ushort
        case .int: self = .int
        case .uint: self = .uint
        case .float, .double: return nil
        }
    }

    internal var scalar: Stanford.PLY.Scalar {
        switch self {
        case .char: .char
        case .uchar: .uchar
        case .short: .short
        case .ushort: .ushort
        case .int: .int
        case .uint: .uint
        }
    }
}
