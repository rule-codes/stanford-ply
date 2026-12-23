extension Stanford.PLY {
    @frozen public struct Name: Hashable, Sendable {
        public let text: String

        public init?(_ text: String) {
            guard !text.isEmpty, text.utf8.allSatisfy({ $0 > 0x20 && $0 != 0x7F }) else { return nil }
            self.text = text
        }

        private init(known text: String) { self.text = text }
    }
}

extension Stanford.PLY.Name {
    public static let vertex = Self(known: "vertex")
    public static let face = Self(known: "face")
    public static let x = Self(known: "x")
    public static let y = Self(known: "y")
    public static let z = Self(known: "z")
    public static let vertexIndices = Self(known: "vertex_indices")
    public static let vertexIndex = Self(known: "vertex_index")
}

extension Stanford.PLY.Name: CustomStringConvertible {
    public var description: String { text }
}
