extension Bluesky.Lexicon {

    public struct Call: Sendable, Hashable {

        public var description: String?

        public var parameters: Bluesky.Lexicon.Schema.Object?

        public var input: Bluesky.Lexicon.Body?

        public var output: Bluesky.Lexicon.Body?

        public var errors: [Bluesky.Lexicon.Refusal]

        public init(
            description: String? = nil,
            parameters: Bluesky.Lexicon.Schema.Object? = nil,
            input: Bluesky.Lexicon.Body? = nil,
            output: Bluesky.Lexicon.Body? = nil,
            errors: [Bluesky.Lexicon.Refusal] = []
        ) {
            self.description = description
            self.parameters = parameters
            self.input = input
            self.output = output
            self.errors = errors
        }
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
