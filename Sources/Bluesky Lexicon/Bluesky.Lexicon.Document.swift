public import Ordinal

extension Bluesky.Lexicon {

    public struct Document: Sendable, Hashable {

        public var id: String

        public var revision: Ordinal?

        public var description: String?

        public var definitions: [Bluesky.Lexicon.Entry]

        public init(
            id: String,
            revision: Ordinal? = nil,
            description: String? = nil,
            definitions: [Bluesky.Lexicon.Entry]
        ) {
            self.id = id
            self.revision = revision
            self.description = description
            self.definitions = definitions
        }
    }
}

extension Bluesky.Lexicon.Document {

    public init(_ value: IETF.RFC.`8259`.Value) throws(Bluesky.Lexicon.Error) {
        let fields = try Bluesky.Lexicon.Fields(value, at: "#")
        guard try fields.integer("lexicon")?.int == 1 else { throw .unexpected(at: fields.path("lexicon")) }
        let id = try fields.text("id")
        var definitions: [Bluesky.Lexicon.Entry] = []
        for (name, member) in try fields.members("defs") {
            definitions.append(.init(name, try Bluesky.Lexicon.Definition(member, at: "\(id)#\(name)")))
        }
        self.init(
            id: id,
            revision: try fields.ordinal("revision"),
            description: try fields.string("description"),
            definitions: definitions
        )
    }
}
