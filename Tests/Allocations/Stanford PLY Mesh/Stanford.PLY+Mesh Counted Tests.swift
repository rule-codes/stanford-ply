#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Mesh
    import Point
    import Stanford_PLY
    import Stanford_PLY_Mesh
    import Testing

    extension Allocations {
        @Test
        func `A document of a mesh makes one array for each it holds`() throws {
            let single = try Mesh<Point<3, Float>>(
                vertices: [Point(x: 0, y: 0, z: 0), Point(x: 1, y: 0, z: 0), Point(x: 0, y: 1, z: 0)],
                faces: [Polygon(0, 1, 2)]
            )
            let double = try Mesh<Point<3, Double>>(
                vertices: [Point(x: 0, y: 0, z: 0), Point(x: 1, y: 0, z: 0), Point(x: 0, y: 1, z: 0)],
                faces: [Polygon(0, 1, 2)]
            )
            Self.record("Stanford.PLY.init(_: Mesh<Point<3, Float>>, encoding: Encoding)", expected: 8) {
                do throws(Stanford.PLY.Error) {
                    Benchmark.consume(try Stanford.PLY(single))
                } catch {
                    Issue.record(error)
                }
            }
            Self.record("Stanford.PLY.init(_: Mesh<Point<3, Double>>, encoding: Encoding)", expected: 8) {
                do throws(Stanford.PLY.Error) {
                    Benchmark.consume(try Stanford.PLY(double))
                } catch {
                    Issue.record(error)
                }
            }
        }
    }
#endif
