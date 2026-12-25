extension Stanford.PLY {
    @frozen public struct Lists: Hashable, Sendable {
        public let lengths: Values
        public let values: Values

        public init(lengths: Values, values: Values) throws(Error) {
            guard lengths.scalar != .float, lengths.scalar != .double else { throw .length }
            var rest = values.size
            for index in 0..<lengths.size {
                guard let length = lengths.length(at: index), length <= rest else { throw .length }
                rest -= length
            }
            guard rest == 0 else { throw .length }
            self.lengths = lengths
            self.values = values
        }
    }
}

extension Stanford.PLY.Lists {
    public var ranges: [Range<Int>] {
        var end = 0
        return (0..<lengths.size).map { index in
            let start = end
            end += lengths.length(at: index) ?? 0
            return start..<end
        }
    }
}
