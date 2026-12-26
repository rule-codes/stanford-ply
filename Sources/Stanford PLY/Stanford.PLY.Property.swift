extension Stanford.PLY {
    @frozen public struct Property: Hashable {
        public let name: Name
        public let column: Column

        public init(_ name: Name, _ column: Column) {
            self.name = name
            self.column = column
        }
    }
}
