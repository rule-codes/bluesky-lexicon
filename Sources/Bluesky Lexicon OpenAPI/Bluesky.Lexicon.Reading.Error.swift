#if OpenAPI
    public import Bluesky_Lexicon
    public import OpenAPI

    extension Bluesky.Lexicon.Reading {

        public enum Error: Swift.Error {

            case duplicate(String)

            case unresolved(String, in: String)

            case description(OpenAPI.Error)
        }
    }

    extension Bluesky.Lexicon.Reading.Error: Swift.Equatable {}
    extension Bluesky.Lexicon.Reading.Error: Swift.Hashable {}
#endif
