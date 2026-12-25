extension Bluesky.Lexicon {

    public struct Entry: Sendable, Hashable {

        public var name: String

        public var definition: Bluesky.Lexicon.Definition

        public init(_ name: String, _ definition: Bluesky.Lexicon.Definition) {
            self.name = name
            self.definition = definition
        }
    }
}
