import Product_Macro

extension Bluesky.Lexicon {

    @Memberwise
    public struct Call: Sendable, Hashable {

        public var description: String?

        public var parameters: Bluesky.Lexicon.Schema.Object?

        public var input: Bluesky.Lexicon.Body?

        public var output: Bluesky.Lexicon.Body?

        public var errors: [Bluesky.Lexicon.Refusal] = []
    }
}

extension Bluesky.Lexicon.Call {

    init(_ fields: Bluesky.Lexicon.Fields) throws(Bluesky.Lexicon.Error) {
        var parameters: Bluesky.Lexicon.Schema.Object?
        if let value = fields.object["parameters"] {
            parameters = try Bluesky.Lexicon.Schema.Object(Bluesky.Lexicon.Fields(value, at: fields.path("parameters")))
        }
        var errors: [Bluesky.Lexicon.Refusal] = []
        for value in try fields.list("errors") {
            let refusal = try Bluesky.Lexicon.Fields(value, at: fields.path("errors"))
            errors.append(.init(try refusal.text("name"), description: try refusal.string("description")))
        }
        self.init(
            description: try fields.string("description"),
            parameters: parameters,
            input: try Bluesky.Lexicon.Body(fields, "input"),
            output: try Bluesky.Lexicon.Body(fields, "output"),
            errors: errors
        )
    }
}
