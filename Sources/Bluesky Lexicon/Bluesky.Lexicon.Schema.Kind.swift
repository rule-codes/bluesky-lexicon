public import Cardinal

extension Bluesky.Lexicon.Schema {

    public indirect enum Kind: Sendable, Hashable {

        case boolean(Bluesky.Lexicon.Schema.Flag)

        case integer(Bluesky.Lexicon.Schema.Integer)

        case string(Bluesky.Lexicon.Schema.Text)

        case bytes(minimum: Cardinal?, maximum: Cardinal?)

        case link

        case blob(accept: [String], maximum: Cardinal?)

        case array(Bluesky.Lexicon.Schema, minimum: Cardinal?, maximum: Cardinal?)

        case object(Bluesky.Lexicon.Schema.Object)

        case token

        case reference(String)

        case union([String], closed: Bool)

        case unknown
    }
}

extension Bluesky.Lexicon.Schema.Kind {

    init(_ fields: Bluesky.Lexicon.Fields) throws(Bluesky.Lexicon.Error) {
        let type = try fields.text("type")
        switch type {
        case "boolean": self = .boolean(try Bluesky.Lexicon.Schema.Flag(fields))
        case "integer": self = .integer(try Bluesky.Lexicon.Schema.Integer(fields))
        case "string": self = .string(try Bluesky.Lexicon.Schema.Text(fields))
        case "bytes": self = .bytes(minimum: try fields.count("minLength"), maximum: try fields.count("maxLength"))
        case "cid-link": self = .link
        case "blob": self = .blob(accept: try fields.strings("accept"), maximum: try fields.count("maxSize"))

        case "array":
            self = .array(
                try Bluesky.Lexicon.Schema(try fields.required("items"), at: fields.path("items")),
                minimum: try fields.count("minLength"),
                maximum: try fields.count("maxLength")
            )

        case "object", "params": self = .object(try Bluesky.Lexicon.Schema.Object(fields))
        case "token": self = .token
        case "ref": self = .reference(try fields.text("ref"))
        case "union": self = .union(try fields.strings("refs"), closed: try fields.flag("closed") ?? false)
        case "unknown": self = .unknown
        default: throw .unsupported(type, at: fields.place)
        }
    }
}
