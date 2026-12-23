extension Stanford.PLY {
    @frozen public enum Encoding: String, Hashable, Sendable, CaseIterable {
        case ascii
        case binaryLittleEndian = "binary_little_endian"
        case binaryBigEndian = "binary_big_endian"
    }
}
