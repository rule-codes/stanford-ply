internal import Byte

extension Stanford.PLY {
    internal struct Header {
        internal private(set) var encoding: Encoding?
        internal private(set) var comments: [Line] = []
        internal private(set) var information: [Line] = []
        internal private(set) var declarations: [Declaration] = []
        internal private(set) var end = 0

        internal init(_ bytes: [Byte]) throws(Error) {
            let ending = try Self.ending(bytes)
            end = 3 + ending.count
            while true {
                let line = try Self.line(of: bytes, at: &end, ending: ending)
                guard try read(line) else { break }
            }
            guard encoding != nil else { throw .format }
        }
    }
}

extension Stanford.PLY.Header {
    private static func ending(_ bytes: [Byte]) throws(Stanford.PLY.Error) -> [UInt8] {
        let start = bytes.prefix(5).lazy.map(\.bitPattern)
        guard start.starts(with: [0x70, 0x6C, 0x79]) else { throw .signature }
        switch (start.dropFirst(3).first, start.dropFirst(4).first) {
        case (0x0D, 0x0A): return [0x0D, 0x0A]
        case (0x0D, _): return [0x0D]
        case (0x0A, _): return [0x0A]
        case (nil, _): throw .truncated
        default: throw .signature
        }
    }

    private static func line(
        of bytes: [Byte],
        at position: inout Int,
        ending: [UInt8]
    ) throws(Stanford.PLY.Error) -> ArraySlice<Byte> {
        guard position < bytes.count else { throw .truncated }
        let rest = bytes[position...]
        let stop = rest.firstIndex { $0.bitPattern == ending[0] } ?? bytes.endIndex
        let after = bytes[stop...].prefix(ending.count).lazy.map(\.bitPattern)
        guard after.isEmpty || after.elementsEqual(ending) else { throw .header }
        position = stop + after.count
        return bytes[rest.startIndex..<stop]
    }

    private mutating func read(_ line: ArraySlice<Byte>) throws(Stanford.PLY.Error) -> Bool {
        let words = line.split { $0.bitPattern == 0x20 || $0.bitPattern == 0x09 }.map { word in
            String(decoding: word.lazy.map(\.bitPattern), as: UTF8.self)
        }
        switch words.first {
        case "end_header":
            guard words.count == 1 else { throw .header }
            return false

        case "comment": comments.append(try Self.remark(line))

        case "obj_info": information.append(try Self.remark(line))

        case "format": try format(words)

        case "element": try element(words)

        case "property": try property(words)

        default: throw .header
        }
        return true
    }

    private static func remark(_ line: ArraySlice<Byte>) throws(Stanford.PLY.Error) -> Stanford.PLY.Line {
        let rest = line.drop { $0.bitPattern == 0x20 || $0.bitPattern == 0x09 }
            .drop { $0.bitPattern != 0x20 && $0.bitPattern != 0x09 }
        guard let remark = Stanford.PLY.Line(Array(rest.dropFirst())) else { throw .header }
        return remark
    }

    private mutating func format(_ words: [String]) throws(Stanford.PLY.Error) {
        guard encoding == nil, words.count == 3, let format = Stanford.PLY.Encoding(rawValue: words[1]) else {
            throw .format
        }
        guard words[2] == "1.0" else { throw .version }
        encoding = format
    }

    private mutating func element(_ words: [String]) throws(Stanford.PLY.Error) {
        guard words.count == 3, let name = Stanford.PLY.Name(words[1]), let count = Int(words[2]), count >= 0 else {
            throw .header
        }
        declarations.append(Stanford.PLY.Declaration(name: name, count: count))
    }

    private mutating func property(_ words: [String]) throws(Stanford.PLY.Error) {
        guard let last = declarations.indices.last, let word = words.last, let name = Stanford.PLY.Name(word) else {
            throw .header
        }
        switch words.count {
        case 3:
            guard let scalar = Stanford.PLY.Scalar(word: words[1]) else { throw .header }
            declarations[last].properties.append((name, nil, scalar))

        case 5:
            guard words[1] == "list",
                let length = Stanford.PLY.Scalar(word: words[2]), length != .float, length != .double,
                let scalar = Stanford.PLY.Scalar(word: words[3])
            else { throw .header }
            declarations[last].properties.append((name, length, scalar))

        default: throw .header
        }
    }
}
