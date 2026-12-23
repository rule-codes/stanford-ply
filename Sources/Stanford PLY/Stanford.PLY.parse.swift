public import Byte

extension Stanford.PLY {
    public static func parse(_ bytes: [Byte]) throws(Error) -> Self {
        let header = try Header(bytes)
        guard let encoding = header.encoding else { throw .format }
        var body = Body(bytes, from: header.end, encoding: encoding)
        var elements: [Element] = []
        elements.reserveCapacity(header.declarations.count)
        for declaration in header.declarations {
            elements.append(try body.element(declaration))
        }
        guard body.isAtEnd else { throw .excess }
        return Self(
            encoding: encoding,
            comments: header.comments,
            information: header.information,
            elements: elements
        )
    }
}
