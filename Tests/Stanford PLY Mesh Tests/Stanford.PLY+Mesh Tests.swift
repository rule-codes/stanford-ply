#if Mesh
    import Mesh
    import Point
    import Stanford_PLY
    import Stanford_PLY_Mesh
    import Testing

    @Suite
    struct `Stanford.PLY+Mesh Tests` {
        @Test(arguments: Stanford.PLY.Encoding.allCases)
        func `A box goes there and back`(_ encoding: Stanford.PLY.Encoding) throws {
            let single = Mesh<Point<3, Float>>.box(lower: Point(x: 0, y: -1, z: 0.1), upper: Point(x: 1, y: 2, z: 3))
            let double = Mesh<Point<3, Double>>.box(lower: Point(x: 0, y: -1, z: 0.1), upper: Point(x: 1, y: 2, z: 3))
            #expect(try Mesh(Stanford.PLY.parse(Stanford.PLY(single, encoding: encoding).serialize())) == single)
            #expect(try Mesh(Stanford.PLY.parse(Stanford.PLY(double, encoding: encoding).serialize())) == double)
        }

        @Test
        func `The box is written with the core elements and properties`() throws {
            let box = Mesh<Point<3, Float>>.box(lower: Point(x: 0, y: 0, z: 0), upper: Point(x: 1, y: 1, z: 1))
            let document = try Stanford.PLY(box)
            #expect(document.elements.map(\.name) == [.vertex, .face])
            #expect(document[.vertex]?.count == 8)
            #expect(document[.face]?.count == 6)
            guard case .list(let lists) = document[.face]?[.vertexIndices] else {
                Issue.record("No faces")
                return
            }
            #expect(lists.lengths == .uchar([4, 4, 4, 4, 4, 4]))
            #expect(lists.values.scalar == .int)
        }

        @Test
        func `The other name of the index list, other types and unknown properties are read`() throws {
            let text = """
                ply
                format ascii 1.0
                element vertex 3
                property int x
                property uchar red
                property double y
                property short z
                element face 1
                property list int uchar vertex_index
                end_header
                0 255 0 0
                1 255 0.5 0
                0 255 1 -4
                3 2 1 0
                """
            let mesh = try Mesh<Point<3, Double>>(Stanford.PLY.parse(Array(utf8: text)))
            #expect(mesh.vertices == [Point(x: 0, y: 0, z: 0), Point(x: 1, y: 0.5, z: 0), Point(x: 0, y: 1, z: -4)])
            #expect(mesh.faces.map { $0.vertices.map { Int(bitPattern: $0) } } == [[2, 1, 0]])
        }

        @Test
        func `Points without faces are a mesh without faces`() throws {
            let points = try Stanford.PLY.Element(
                .vertex,
                count: 1,
                properties: [.x, .y, .z].map { Stanford.PLY.Property($0, .scalar(.float([1]))) }
            )
            let mesh = try Mesh<Point<3, Float>>(Stanford.PLY(encoding: .ascii, elements: [points]))
            #expect(mesh.vertices == [Point(x: 1, y: 1, z: 1)])
            #expect(mesh.faces.isEmpty)
        }

        @Test
        func `A face of more corners than a byte counts is written with wider lengths`() throws {
            let zeros = Stanford.PLY.Values.float(Array(repeating: 0, count: 256))
            let points = try Stanford.PLY.Element(
                .vertex,
                count: 256,
                properties: [.x, .y, .z].map { Stanford.PLY.Property($0, .scalar(zeros)) }
            )
            let lists = try Stanford.PLY.Lists(lengths: .ushort([256]), values: .int((0..<256).map { $0 }))
            let face = try Stanford.PLY.Element(
                .face,
                count: 1,
                properties: [Stanford.PLY.Property(.vertexIndices, .list(lists))]
            )
            let mesh = try Mesh<Point<3, Float>>(Stanford.PLY(encoding: .ascii, elements: [points, face]))
            guard case .list(let written) = try Stanford.PLY(mesh)[.face]?[.vertexIndices] else {
                Issue.record("No faces")
                return
            }
            #expect(written.lengths == .uint([256]))
            #expect(written.values == lists.values)
        }

        @Test
        func `A document that is no mesh is refused`() throws {
            let points = try Stanford.PLY.Element(
                .vertex,
                count: 3,
                properties: [.x, .y, .z].map { Stanford.PLY.Property($0, .scalar(.float([0, 1, 2]))) }
            )
            #expect(throws: Stanford.PLY.Error.vertices) {
                try Mesh<Point<3, Float>>(Stanford.PLY(encoding: .ascii, elements: []))
            }
            for corners: [Int32] in [[0, 1], [0, 1, 3], [0, 1, -1]] {
                let face = try Stanford.PLY.Element(
                    .face,
                    count: 1,
                    properties: [
                        Stanford.PLY.Property(
                            .vertexIndices,
                            .list(try Stanford.PLY.Lists(lengths: .uchar([UInt8(corners.count)]), values: .int(corners)))
                        )
                    ]
                )
                #expect(throws: Stanford.PLY.Error.faces) {
                    try Mesh<Point<3, Float>>(Stanford.PLY(encoding: .ascii, elements: [points, face]))
                }
            }
        }
    }
#endif
