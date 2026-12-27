extension Stanford.PLY {
    internal struct Declaration {
        internal let name: Name
        internal let count: Int
        internal var properties: [(name: Name, length: Scalar.Whole?, scalar: Scalar)] = []
    }
}
