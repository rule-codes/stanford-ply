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

        private init<Number>(
            _ mesh: Mesh<Point<3, Number>>,
            encoding: Encoding,
            values: ([Number]) -> Values
        ) throws(Error) {
            guard UInt32(exactly: mesh.vertices.count) != nil else { throw .length }
            let lengths = mesh.faces.map { $0.vertices.count }
            let corners = mesh.faces.flatMap { face in face.vertices.map { UInt32(Int(bitPattern: $0)) } }
            let signed = Int32(exactly: mesh.vertices.count) != nil
            let lists = try Lists(
                lengths: lengths.allSatisfy { UInt8(exactly: $0) != nil }
                    ? .uchar(lengths.map { UInt8($0) }) : .uint(lengths.map { UInt32($0) }),
                values: signed ? .int(corners.map { Int32($0) }) : .uint(corners)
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
