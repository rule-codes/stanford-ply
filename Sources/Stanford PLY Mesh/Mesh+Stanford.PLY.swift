#if Mesh
    public import Mesh
    public import Point
    public import Polygon
    public import Stanford_PLY

    extension Mesh {
        @inlinable
        public init<Number: BinaryFloatingPoint>(
            _ document: Stanford.PLY
        ) throws(Stanford.PLY.Error) where Vertex == Point<3, Number> {
            guard let vertex = document[.vertex],
                case .scalar(let x) = vertex[.x], case .scalar(let y) = vertex[.y], case .scalar(let z) = vertex[.z]
            else { throw .vertices }
            let (xs, ys, zs): ([Number], [Number], [Number]) = (x.converted(), y.converted(), z.converted())
            let vertices = zip(xs, zip(ys, zs)).map { x, rest in Point(x: x, y: rest.0, z: rest.1) }
            var faces: [Polygon<Index<Vertex>>] = []
            if let face = document[.face] {
                guard case .list(let lists) = face[.vertexIndices] ?? face[.vertexIndex],
                    let corners = lists.values.ordinals
                else { throw .faces }
                var rest = corners[...]
                do throws(Polygon<Index<Vertex>>.Error) {
                    faces = try lists.ranges.map { range throws(Polygon<Index<Vertex>>.Error) in
                        let indices = rest.prefix(range.count).map { Index<Vertex>(_unchecked: $0) }
                        rest = rest.dropFirst(range.count)
                        return try Polygon(vertices: indices)
                    }
                } catch {
                    throw .faces
                }
            }
            do throws(Mesh.Error) {
                try self.init(vertices: vertices, faces: faces)
            } catch {
                throw .faces
            }
        }
    }
#endif
