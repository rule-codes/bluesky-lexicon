public import Cardinal

extension Bluesky.Lexicon.Schema {

    public struct Text: Sendable, Hashable {

        public var format: String?

        public var fallback: String?

        public var constant: String?

        public var values: [String]

        public var known: [String]

        public var minimum: Cardinal?

        public var maximum: Cardinal?

        public var graphemes: Cardinal?

        public init(
            format: String? = nil,
            fallback: String? = nil,
            constant: String? = nil,
            values: [String] = [],
            known: [String] = [],
            minimum: Cardinal? = nil,
            maximum: Cardinal? = nil,
            graphemes: Cardinal? = nil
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
            minimum: try fields.count("minLength"),
            maximum: try fields.count("maxLength"),
            graphemes: try fields.count("maxGraphemes")
        )
    }
}
