public import IETF_RFC_8259
import Product_Macro

extension Bluesky.Lexicon.Schema {

    @Memberwise
    public struct Integer: Sendable, Hashable {

        public var minimum: IETF.RFC.`8259`.Number?

        public var maximum: IETF.RFC.`8259`.Number?

        public var fallback: IETF.RFC.`8259`.Number?

        public var constant: IETF.RFC.`8259`.Number?

        public var values: [IETF.RFC.`8259`.Number] = []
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
