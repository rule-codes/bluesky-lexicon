extension Bluesky.Lexicon.Schema {

    public struct Text: Sendable, Hashable {

        public var format: String?

        public var fallback: String?

        public var constant: String?

        public var values: [String]

        public var known: [String]

        public var minimum: Int?

        public var maximum: Int?

        public var graphemes: Int?

        public init(
            format: String? = nil,
            fallback: String? = nil,
            constant: String? = nil,
            values: [String] = [],
            known: [String] = [],
            minimum: Int? = nil,
            maximum: Int? = nil,
            graphemes: Int? = nil
        ) {
            self.format = format
            self.fallback = fallback
            self.constant = constant
            self.values = values
            self.known = known
            self.minimum = minimum
            self.maximum = maximum
            self.graphemes = graphemes
        }
    }
}

extension Bluesky.Lexicon.Schema.Text {

    init(_ fields: Bluesky.Lexicon.Fields) throws(Bluesky.Lexicon.Error) {
        self.init(
            format: try fields.string("format"),
            fallback: try fields.string("default"),
            constant: try fields.string("const"),
            values: try fields.strings("enum"),
            known: try fields.strings("knownValues"),
            minimum: try fields.integer("minLength"),
            maximum: try fields.integer("maxLength"),
            graphemes: try fields.integer("maxGraphemes")
        )
    }
}
