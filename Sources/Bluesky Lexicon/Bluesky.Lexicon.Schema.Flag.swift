extension Bluesky.Lexicon.Schema {

    public struct Flag: Sendable, Hashable {

        public var fallback: Bool?

        public var constant: Bool?

        public init(fallback: Bool? = nil, constant: Bool? = nil) {
            self.fallback = fallback
            self.constant = constant
        }
    }
}

extension Bluesky.Lexicon.Schema.Flag {

    init(_ fields: Bluesky.Lexicon.Fields) throws(Bluesky.Lexicon.Error) {
        self.init(fallback: try fields.flag("default"), constant: try fields.flag("const"))
    }
}
