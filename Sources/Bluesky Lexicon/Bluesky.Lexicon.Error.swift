extension Bluesky.Lexicon {

    public enum Error: Swift.Error, Hashable {

        case missing(String, at: String)

        case unexpected(at: String)

        case unsupported(String, at: String)
    }
}

extension Bluesky.Lexicon.Error: CustomStringConvertible {

    public var description: String {
        switch self {
        case .missing(let name, let place): "\(place): \(name) is missing"
        case .unexpected(let place): "\(place): a value of another kind stands here"
        case .unsupported(let kind, let place): "\(place): the type \(kind) is not one Lexicon defines"
        }
    }
}
