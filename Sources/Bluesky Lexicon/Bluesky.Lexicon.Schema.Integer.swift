extension Bluesky.Lexicon.Schema {

    public struct Integer: Sendable, Hashable {

        public var minimum: Int?

        public var maximum: Int?

        public var fallback: Int?

        public var constant: Int?

        public var values: [Int]

        public init(
            minimum: Int? = nil,
            maximum: Int? = nil,
            fallback: Int? = nil,
            constant: Int? = nil,
            values: [Int] = []
        ) {
            self.minimum = minimum
            self.maximum = maximum
            self.fallback = fallback
            self.constant = constant
            self.values = values
        }
    }
}

extension Bluesky.Lexicon.Schema.Integer {

    init(_ fields: Bluesky.Lexicon.Fields) throws(Bluesky.Lexicon.Error) {
        var values: [Int] = []
        for value in try fields.list("enum") {
            guard let number = value.number?.int else { throw .unexpected(at: fields.path("enum")) }
            values.append(number)
        }
        self.init(
            minimum: try fields.integer("minimum"),
            maximum: try fields.integer("maximum"),
            fallback: try fields.integer("default"),
            constant: try fields.integer("const"),
            values: values
        )
    }
}
