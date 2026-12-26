public import IETF_RFC_8259

extension Bluesky.Lexicon.Schema {

    public struct Integer: Sendable, Hashable {

        public var minimum: IETF.RFC.`8259`.Number?

        public var maximum: IETF.RFC.`8259`.Number?

        public var fallback: IETF.RFC.`8259`.Number?

        public var constant: IETF.RFC.`8259`.Number?

        public var values: [IETF.RFC.`8259`.Number]

        public init(
            minimum: IETF.RFC.`8259`.Number? = nil,
            maximum: IETF.RFC.`8259`.Number? = nil,
            fallback: IETF.RFC.`8259`.Number? = nil,
            constant: IETF.RFC.`8259`.Number? = nil,
            values: [IETF.RFC.`8259`.Number] = []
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
        var values: [IETF.RFC.`8259`.Number] = []
        for value in try fields.list("enum") {
            guard let number = value.number, number.int != nil else { throw .unexpected(at: fields.path("enum")) }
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
