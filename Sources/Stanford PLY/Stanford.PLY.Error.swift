extension Stanford.PLY {
    @frozen public enum Error: Swift::Error, Hashable {
        case signature
        case format
        case version
        case header
        case truncated
        case value
        case excess
        case length
        case vertices
        case faces
        case cancelled
    }
}
