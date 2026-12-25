extension Bluesky.Lexicon {

    struct Fields {

        let object: IETF.RFC.`8259`.Object

        let place: String

        init(_ value: IETF.RFC.`8259`.Value, at place: String) throws(Bluesky.Lexicon.Error) {
            guard let object = value.object else { throw .unexpected(at: place) }
            self.object = object
            self.place = place
        }
    }
}

extension Bluesky.Lexicon.Fields {

    func path(_ name: String) -> String { "\(place)/\(name)" }

    func required(_ name: String) throws(Bluesky.Lexicon.Error) -> IETF.RFC.`8259`.Value {
        guard let value = object[name] else { throw .missing(name, at: place) }
        return value
    }

    func string(_ name: String) throws(Bluesky.Lexicon.Error) -> String? {
        guard let value = object[name] else { return nil }
        guard let text = value.string else { throw .unexpected(at: path(name)) }
        return text
    }

    func text(_ name: String) throws(Bluesky.Lexicon.Error) -> String {
        guard let text = try string(name) else { throw .missing(name, at: place) }
        return text
    }

    func integer(_ name: String) throws(Bluesky.Lexicon.Error) -> Int? {
        guard let value = object[name] else { return nil }
        guard let number = value.number?.int else { throw .unexpected(at: path(name)) }
        return number
    }

    func flag(_ name: String) throws(Bluesky.Lexicon.Error) -> Bool? {
        guard let value = object[name] else { return nil }
        guard let flag = value.bool else { throw .unexpected(at: path(name)) }
        return flag
    }

    func list(_ name: String) throws(Bluesky.Lexicon.Error) -> [IETF.RFC.`8259`.Value] {
        guard let value = object[name] else { return [] }
        guard let array = value.array else { throw .unexpected(at: path(name)) }
        return Array(array)
    }

    func strings(_ name: String) throws(Bluesky.Lexicon.Error) -> [String] {
        var strings: [String] = []
        for value in try list(name) {
            guard let text = value.string else { throw .unexpected(at: path(name)) }
            strings.append(text)
        }
        return strings
    }

    func members(_ name: String) throws(Bluesky.Lexicon.Error) -> IETF.RFC.`8259`.Object {
        guard let value = object[name] else { return IETF.RFC.`8259`.Object() }
        guard let members = value.object else { throw .unexpected(at: path(name)) }
        return members
    }
}
