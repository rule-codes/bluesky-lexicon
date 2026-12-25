extension Bluesky.Lexicon {

    public enum Definition: Sendable, Hashable {

        case query(Bluesky.Lexicon.Call)

        case procedure(Bluesky.Lexicon.Call)

        case subscription(Bluesky.Lexicon.Call)

        case record(Bluesky.Lexicon.Schema)

        case permissions

        case schema(Bluesky.Lexicon.Schema)
    }
}

extension Bluesky.Lexicon.Definition {

    init(_ value: IETF.RFC.`8259`.Value, at place: String) throws(Bluesky.Lexicon.Error) {
        let fields = try Bluesky.Lexicon.Fields(value, at: place)
        switch try fields.text("type") {
        case "query": self = .query(try Bluesky.Lexicon.Call(fields))
        case "procedure": self = .procedure(try Bluesky.Lexicon.Call(fields))
        case "subscription": self = .subscription(try Bluesky.Lexicon.Call(fields))
        case "permission-set": self = .permissions

        case "record":
            var record = try Bluesky.Lexicon.Schema(try fields.required("record"), at: fields.path("record"))
            record.description = try fields.string("description") ?? record.description
            self = .record(record)

        default: self = .schema(try Bluesky.Lexicon.Schema(value, at: place))
        }
    }
}
