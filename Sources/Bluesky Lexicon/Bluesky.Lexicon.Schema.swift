extension Bluesky.Lexicon {

    public struct Schema: Sendable, Hashable {

        public var description: String?

        public var kind: Kind

        public init(_ kind: Kind, description: String? = nil) {
            self.kind = kind
            self.description = description
        }
    }
}

extension Bluesky.Lexicon.Schema {

    public init(_ value: IETF.RFC.`8259`.Value, at place: String) throws(Bluesky.Lexicon.Error) {
        let fields = try Bluesky.Lexicon.Fields(value, at: place)
        self.init(try Kind(fields), description: try fields.string("description"))
    }
}
