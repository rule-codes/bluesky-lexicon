extension Bluesky.Lexicon.Schema {

    public struct Object: Sendable, Hashable {

        public var properties: [Bluesky.Lexicon.Schema.Property]

        public var required: [String]

        public var nullable: [String]

        public init(
            properties: [Bluesky.Lexicon.Schema.Property] = [],
            required: [String] = [],
            nullable: [String] = []
        ) {
            self.properties = properties
            self.required = required
            self.nullable = nullable
        }
    }
}

extension Bluesky.Lexicon.Schema.Object {

    init(_ fields: Bluesky.Lexicon.Fields) throws(Bluesky.Lexicon.Error) {
        var properties: [Bluesky.Lexicon.Schema.Property] = []
        for (name, member) in try fields.members("properties") {
            let schema = try Bluesky.Lexicon.Schema(member, at: fields.path("properties/\(name)"))
            properties.append(.init(name, schema))
        }
        self.init(
            properties: properties,
            required: try fields.strings("required"),
            nullable: try fields.strings("nullable")
        )
    }
}
