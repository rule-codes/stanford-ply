extension Stanford.PLY.Property {
    @frozen public enum Column: Hashable, Sendable {
        case scalar(Stanford.PLY.Values)
        case list(Stanford.PLY.Lists)
    }
}

extension Stanford.PLY.Property.Column {
    internal var size: Int {
        switch self {
        case .scalar(let values): values.size
        case .list(let lists): lists.lengths.size
        }
    }
}
