#if Mesh
    public import Mesh
    public import Point
    public import Stanford_PLY

    extension Stanford.PLY {
        public init(
            _ mesh: Mesh<Point<3, Float>>,
            encoding: Encoding = .binaryLittleEndian
        ) throws(Error) {
            try self.init(mesh, encoding: encoding) { .float($0) }
        }

        public init(
            _ mesh: Mesh<Point<3, Double>>,
            encoding: Encoding = .binaryLittleEndian
        ) throws(Error) {
            try self.init(mesh, encoding: encoding) { .double($0) }
        }

        private static func values<Number, Short: FixedWidthInteger, Long: FixedWidthInteger>(
            _ face: Face,
            of mesh: Mesh<Point<3, Number>>,
            upTo largest: Int,
            short: ([Short]) -> Values,
            long: ([Long]) -> Values
        ) throws(Error) -> Values {
            do throws(Error) {
                return short(try numbers(face, of: mesh, upTo: largest))
            } catch {
                return long(try numbers(face, of: mesh, upTo: largest))
            }
        }

        private static func numbers<Number, Item: FixedWidthInteger>(
            _ face: Face,
            of mesh: Mesh<Point<3, Number>>,
            upTo largest: Int
        ) throws(Error) -> [Item] {
            guard Item(exactly: largest) != nil else { throw .length }
            return switch face {
            case .lengths: mesh.faces.map { Item(truncatingIfNeeded: $0.vertices.count) }
            case .corners: mesh.faces.flatMap { $0.vertices.lazy.map { Item(truncatingIfNeeded: Int(bitPattern: $0)) } }
            }
        }

        private init<Number>(
            _ mesh: Mesh<Point<3, Number>>,
            encoding: Encoding,
            values: ([Number]) -> Values
        ) throws(Error) {
            let lists = try Lists(
                lengths: Self.values(
                    .lengths,
                    of: mesh,
                    upTo: mesh.faces.reduce(0) { max($0, $1.vertices.count) },
                    short: Values.uchar,
                    long: Values.uint
                ),
                values: Self.values(
                    .corners,
                    of: mesh,
                    upTo: mesh.vertices.count,
                    short: Values.int,
                    long: Values.uint
                )
            )
            self.init(
                encoding: encoding,
                elements: [
                    try Element(
                        .vertex,
                        count: Cardinal(UInt(mesh.vertices.count)),
                        properties: [
                            Property(.x, .scalar(values(mesh.vertices.map { $0.x }))),
                            Property(.y, .scalar(values(mesh.vertices.map { $0.y }))),
                            Property(.z, .scalar(values(mesh.vertices.map { $0.z }))),
                        ]
                    ),
                    try Element(
                        .face,
                        count: Cardinal(UInt(mesh.faces.count)),
                        properties: [Property(.vertexIndices, .list(lists))]
                    ),
                ]
            )
        }
    }
#endif
