internal import Cardinal

extension Stanford.PLY.Property {
    @frozen public enum Column: Hashable {
        case scalar(Stanford.PLY.Values)
        case list(Stanford.PLY.Lists)
    }
}

extension Stanford.PLY.Property.Column {
    internal var count: Cardinal {
        switch self {
        case .scalar(let values): values.count
        case .list(let lists): lists.lengths.count
        }
    }

    internal var indices: Range<Int> {
        switch self {
        case .scalar(let values): values.indices
        case .list(let lists): lists.lengths.indices
        }
    }
}
