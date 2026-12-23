extension Stanford.PLY {
    @frozen public struct Lists: Hashable, Sendable {
        public let lengths: Values
        public let values: Values

        public init(lengths: Values, values: Values) throws(Error) {
            guard let counts = lengths.ordinals else { throw .length }
            var rest = values.size
            for count in counts {
                guard let length = Int(exactly: count), length <= rest else { throw .length }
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
        return (lengths.ordinals ?? []).map { length in
            let start = end
            end += Int(bitPattern: length)
            return start..<end
        }
    }
}
