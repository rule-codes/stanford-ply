extension Stanford {
    @frozen public struct PLY: Hashable, Sendable {
        public var encoding: Encoding
        public var comments: [Line]
        public var information: [Line]
        public var elements: [Element]

        public init(
            encoding: Encoding,
            comments: [Line] = [],
            information: [Line] = [],
            elements: [Element]
        ) {
            self.encoding = encoding
            self.comments = comments
            self.information = information
            self.elements = elements
        }
    }
}

extension Stanford.PLY {
    public subscript(_ name: Name) -> Element? {
        elements.first { $0.name == name }
    }
}
