#if Mesh
    public import Mesh
    public import Point
    internal import Polygon
    public import Stanford_PLY

    extension Mesh {
        public init<Number: BinaryFloatingPoint>(
            _ document: Stanford.PLY
        ) throws(Stanford.PLY.Error) where Vertex == Point<3, Number> {
            guard let vertex = document[.vertex],
                case .scalar(let x) = vertex[.x], case .scalar(let y) = vertex[.y], case .scalar(let z) = vertex[.z]
            else { throw .vertices }
            let (xs, ys, zs): ([Number], [Number], [Number]) = (x.converted(), y.converted(), z.converted())
            let vertices = xs.indices.map { Point(x: xs[$0], y: ys[$0], z: zs[$0]) }
            var faces: [Polygon<Index<Vertex>>] = []
            if let face = document[.face] {
                guard case .list(let lists) = face[.vertexIndices] ?? face[.vertexIndex],
                    let corners = lists.values.ordinals
                else { throw .faces }
                for range in lists.ranges {
                    guard range.count >= 3 else { throw .faces }
                    let indices = corners[range].map { Index<Vertex>(_unchecked: $0) }
                    faces.append(Polygon(indices[0], indices[1], indices[2], remaining: Array(indices.dropFirst(3))))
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
