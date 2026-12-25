extension Bluesky.Lexicon {

    public struct Body: Sendable, Hashable {

        public var encoding: String

        public var description: String?

        public var schema: Bluesky.Lexicon.Schema?

        public init(encoding: String, description: String? = nil, schema: Bluesky.Lexicon.Schema? = nil) {
            self.encoding = encoding
            self.description = description
            self.schema = schema
        }
    }
}

extension Bluesky.Lexicon.Body {

    init?(_ call: Bluesky.Lexicon.Fields, _ name: String) throws(Bluesky.Lexicon.Error) {
        guard let value = call.object[name] else { return nil }
        let fields = try Bluesky.Lexicon.Fields(value, at: call.path(name))
        var schema: Bluesky.Lexicon.Schema?
        if let value = fields.object["schema"] {
            schema = try Bluesky.Lexicon.Schema(value, at: fields.path("schema"))
        }
        self.init(encoding: try fields.text("encoding"), description: try fields.string("description"), schema: schema)
    }
}
