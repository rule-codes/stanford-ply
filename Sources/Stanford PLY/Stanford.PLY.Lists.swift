extension Stanford.PLY {
    @frozen public struct Lists: Hashable {
        public let lengths: Values
        public let values: Values

        public init(lengths: Values, values: Values) throws(Error) {
            var rest = UInt(bitPattern: values.indices.count)
            for index in lengths.indices {
                guard let length = lengths.length(at: index), length <= rest else { throw .length }
                rest -= length
            }
            guard rest == 0, Scalar.Whole(lengths.scalar) != nil else { throw .length }
            self.lengths = lengths
            self.values = values
        }
    }
}

extension Stanford.PLY.Lists {
    public var ranges: [Range<Int>] {
        var end = 0
        return lengths.indices.map { index in
            let range = lengths.range(at: index, from: end)
            end = range.upperBound
            return range
        }
    }
}
