#if Command
    public import Bluesky_Lexicon_OpenAPI

    extension Bluesky.Lexicon.Command {

        public enum Error: Swift.Error {

            case file(String, any Swift.Error)

            case lexicon(String, Bluesky.Lexicon.Error)

            case reading(Bluesky.Lexicon.Reading.Error)
        }
    }

    extension Bluesky.Lexicon.Command.Error: CustomStringConvertible {

        public var description: String {
            switch self {
            case .file(let path, let error): "\(path): \(error)"
            case .lexicon(let path, let error): "\(path): \(error)"
            case .reading(let error): "the lexicons cannot be read together: \(error)"
            }
        }
    }
#endif
