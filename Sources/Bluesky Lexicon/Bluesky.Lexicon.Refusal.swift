extension Bluesky.Lexicon {

    public struct Refusal: Sendable, Hashable {

        public var name: String

        public var description: String?

        public init(_ name: String, description: String? = nil) {
            self.name = name
            self.description = description
        }
    }
}
