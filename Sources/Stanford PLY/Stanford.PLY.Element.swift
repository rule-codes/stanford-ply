public import Cardinal

extension Stanford.PLY {
    @frozen public struct Element: Hashable, Sendable {
        public let name: Name
        public let count: Cardinal
        public let properties: [Property]

        public init(_ name: Name, count: Cardinal, properties: [Property]) throws(Error) {
            guard properties.allSatisfy({ Cardinal(UInt($0.column.size)) == count }) else { throw .length }
            self.name = name
            self.count = count
            self.properties = properties
        }
    }
}

extension Stanford.PLY.Element {
    public subscript(_ name: Stanford.PLY.Name) -> Stanford.PLY.Property.Column? {
        properties.first { $0.name == name }?.column
    }
}
