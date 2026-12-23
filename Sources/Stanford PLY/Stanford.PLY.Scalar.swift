extension Stanford.PLY {
    @frozen public enum Scalar: String, Hashable, Sendable, CaseIterable {
        case char
        case uchar
        case short
        case ushort
        case int
        case uint
        case float
        case double
    }
}

extension Stanford.PLY.Scalar {
    internal init?(word: String) {
        switch word {
        case "char", "int8": self = .char
        case "uchar", "uint8": self = .uchar
        case "short", "int16": self = .short
        case "ushort", "uint16": self = .ushort
        case "int", "int32": self = .int
        case "uint", "uint32": self = .uint
        case "float", "float32": self = .float
        case "double", "float64": self = .double
        default: return nil
        }
    }

    internal var size: Int {
        switch self {
        case .char, .uchar: 1
        case .short, .ushort: 2
        case .int, .uint, .float: 4
        case .double: 8
        }
    }
}
