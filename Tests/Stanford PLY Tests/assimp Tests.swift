import Byte
import File_System
import File_System_Test_Support
import Process
import Standard_Library_Extensions_Test_Support
import Stanford_PLY
import Testing

@Suite(.hang)
struct `assimp Tests` {
    @Test(.hang, arguments: `assimp Tests`.files)
    func `a sample is read, or refused for its listed reason`(_ file: String) throws {
        let bytes = try Self.bytes(of: file)
        var refusal: Stanford.PLY.Error?
        do throws(Stanford.PLY.Error) {
            _ = try Stanford.PLY.parse(bytes)
        } catch {
            refusal = error
        }
        #expect(refusal == Self.refused[file]?.error)
    }
}

extension `assimp Tests` {
    struct Refusal: Sendable {
        let error: Stanford.PLY.Error

        let reason: String
    }

    struct Unfetched: Swift.Error {
        let file: String

        let said: String
    }

    static let files = [
        "Wuson.ply",
        "cube.ply",
        "cube_binary.ply",
        "cube_binary_header_with_RN_newline.ply",
        "cube_binary_starts_with_nl.ply",
        "cube_uv.ply",
        "float-color.ply",
        "issue623.ply",
        "payload_JVN42386607",
        "points.ply",
        "pond.0.ply",
    ]

    static let refused: [String: Refusal] = [
        "Wuson.ply": Refusal(error: .header, reason: "a line of the header starts with `Created` and not with `comment`"),
        "cube_binary_header_with_RN_newline.ply": Refusal(error: .header, reason: "`end_header` ends with CR LF where the lines before it end with LF"),
        "issue623.ply": Refusal(error: .truncated, reason: "the vertex element declares a list that no row of the body carries"),
        "payload_JVN42386607": Refusal(error: .format, reason: "the format line has no version"),
    ]

    static let fetched: [String: Int] = [
        "Wuson.ply": 915_754,
        "pond.0.ply": 2_171_857,
    ]

    static let commit = "443680bc3b414fe2044114676067eeb1ee177d17"

    static func bytes(of file: String) throws -> [Byte] {
        guard let size = fetched[file] else {
            let folder = #filePath.prefix(upTo: #filePath.lastIndex { $0 == "/" || $0 == "\\" } ?? #filePath.endIndex)
            return try File.System.Read.Full.bytes(at: try File.Path(validating: folder + "/Fixtures/assimp/" + file))
        }
        return try File.Directory.temporary { directory throws in
            let clone = directory.path.string
            _ = try git(["init", "--quiet", clone])
            _ = try git(["-C", clone, "remote", "add", "origin", "https://github.com/assimp/assimp"])
            _ = try git(["-C", clone, "fetch", "--quiet", "--depth", "1", "--filter=blob:none", "origin", commit])
            let received = try git(["-C", clone, "cat-file", "blob", commit + ":test/models/PLY/" + file])
            guard received.count == size else { throw Unfetched(file: file, said: "\(received.count) bytes") }
            return [Byte](bitPatterns: received)
        }
    }

    static func git(_ arguments: [String]) throws -> [UInt8] {
        let output = try Process.Spawn.run(
            Process.Spawn.Configuration(
                executable: "git",
                arguments: arguments,
                stdout: .pipe,
                stderr: .pipe,
                timeout: .seconds(300)
            )
        )
        guard output.succeeded else { throw Unfetched(file: arguments.joined(separator: " "), said: output.error) }
        return output.stdout ?? []
    }
}
