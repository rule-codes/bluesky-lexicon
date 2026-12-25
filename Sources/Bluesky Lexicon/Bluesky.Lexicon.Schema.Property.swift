extension Bluesky.Lexicon.Schema {

    public struct Property: Sendable, Hashable {

        public var name: String

        public var schema: Bluesky.Lexicon.Schema

        public init(_ name: String, _ schema: Bluesky.Lexicon.Schema) {
            self.name = name
            self.schema = schema
        }
    }
}
