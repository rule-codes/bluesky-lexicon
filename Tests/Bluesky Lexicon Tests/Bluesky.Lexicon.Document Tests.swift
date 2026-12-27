import Bluesky_Lexicon
import Testing

@Suite
struct `Bluesky.Lexicon.Document Tests` {
    static func document(_ definitions: IETF.RFC.`8259`.Value) throws -> Bluesky.Lexicon.Document {
        try Bluesky.Lexicon.Document(["lexicon": 1, "id": "com.example.note", "defs": definitions])
    }

    @Test
    func `reads a query with its parameters, reply and errors`() throws {
        let document = try Self.document([
            "main": [
                "type": "query",
                "parameters": ["type": "params", "required": ["uri"], "properties": ["uri": ["type": "string"]]],
                "output": ["encoding": "application/json", "schema": ["type": "ref", "ref": "#view"]],
                "errors": [["name": "NotFound"]],
            ]
        ])
        let entry = try #require(document.definitions.first)
        guard case .query(let call) = entry.definition else {
            Issue.record("not a query")
            return
        }
        #expect(call.parameters?.required == ["uri"])
        #expect(call.output?.schema?.kind == .reference("#view"))
        #expect(call.errors.map(\.name) == ["NotFound"])
    }

    @Test
    func `keeps the order of definitions and properties`() throws {
        let document = try Self.document([
            "b": ["type": "object", "properties": ["z": ["type": "boolean"], "a": ["type": "cid-link"]]],
            "a": ["type": "token"],
        ])
        #expect(document.definitions.map(\.name) == ["b", "a"])
        let first = try #require(document.definitions.first)
        guard case .schema(let schema) = first.definition, case .object(let object) = schema.kind else {
            Issue.record("not an object")
            return
        }
        #expect(object.properties.map(\.name) == ["z", "a"])
    }

    @Test
    func `refuses a type Lexicon does not define`() {
        #expect(throws: (any Swift.Error).self) { try Self.document(["main": ["type": "tuple"]]) }
    }

    @Test
    func `refuses another version of Lexicon`() {
        #expect(throws: (any Swift.Error).self) {
            try Bluesky.Lexicon.Document(["lexicon": 2, "id": "com.example.note", "defs": [:]])
        }
    }

    @Test
    func `refuses a negative length`() {
        #expect(throws: Bluesky.Lexicon.Error.self) {
            try Self.document(["main": ["type": "string", "maxLength": -1]])
        }
    }

    @Test
    func `reads the revision of a lexicon`() throws {
        let document = try Bluesky.Lexicon.Document(
            ["lexicon": 1, "id": "com.example.note", "revision": 2, "defs": ["main": ["type": "token"]]]
        )
        #expect(document.revision == 2)
    }
}
