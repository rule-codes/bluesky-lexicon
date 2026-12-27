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

    static func schema(_ value: IETF.RFC.`8259`.Value) throws -> Bluesky.Lexicon.Schema {
        try Bluesky.Lexicon.Schema(value, at: "#")
    }

    @Test
    func `reads all a boolean or an integer states`() throws {
        let flag = Bluesky.Lexicon.Schema.Flag(fallback: true, constant: false)
        #expect(try Self.schema(["type": "boolean", "default": true, "const": false]).kind == .boolean(flag))
        let size = Bluesky.Lexicon.Schema.Integer(minimum: .init(1), maximum: .init(9), fallback: .init(3), constant: .init(4), values: [.init(3), .init(4)])
        let value: IETF.RFC.`8259`.Value = [
            "type": "integer", "minimum": 1, "maximum": 9, "default": 3, "const": 4, "enum": [3, 4],
        ]
        #expect(try Self.schema(value).kind == .integer(size))
    }

    @Test
    func `reads all a text states`() throws {
        let value: IETF.RFC.`8259`.Value = [
            "type": "string", "format": "did", "default": "a", "const": "b", "enum": ["a", "b"],
            "knownValues": ["c"], "minLength": 1, "maxLength": 20, "maxGraphemes": 2,
        ]
        let text = Bluesky.Lexicon.Schema.Text(
            format: "did",
            fallback: "a",
            constant: "b",
            values: ["a", "b"],
            known: ["c"],
            minimum: 1,
            maximum: 20,
            graphemes: 2
        )
        #expect(try Self.schema(value).kind == .string(text))
    }

    @Test
    func `reads the bounds of bytes, a file and a list`() throws {
        #expect(try Self.schema(["type": "bytes", "minLength": 1, "maxLength": 2]).kind == .bytes(minimum: 1, maximum: 2))
        let file: IETF.RFC.`8259`.Value = ["type": "blob", "accept": ["image/*"], "maxSize": 1000]
        #expect(try Self.schema(file).kind == .blob(accept: ["image/*"], maximum: 1000))
        let list: IETF.RFC.`8259`.Value = ["type": "array", "items": ["type": "token"], "minLength": 0, "maxLength": 5]
        let token = Bluesky.Lexicon.Schema(.token)
        #expect(try Self.schema(list).kind == .array(token, minimum: 0, maximum: 5))
    }

    @Test
    func `reads an object, a reference, a union and what is unknown`() throws {
        let item: IETF.RFC.`8259`.Value = [
            "type": "object", "required": ["a"], "nullable": ["b"], "properties": ["a": ["type": "unknown"]],
        ]
        let property = Bluesky.Lexicon.Schema.Property("a", Bluesky.Lexicon.Schema(.unknown))
        let object = Bluesky.Lexicon.Schema.Object(properties: [property], required: ["a"], nullable: ["b"])
        #expect(try Self.schema(item).kind == .object(object))
        let view = Bluesky.Lexicon.Schema(.reference("#item"), description: "An item.")
        #expect(try Self.schema(["type": "ref", "ref": "#item", "description": "An item."]) == view)
        #expect(try Self.schema(["type": "union", "refs": ["#item"]]).kind == .union(["#item"], closed: false))
        #expect(try Self.schema(["type": "union", "refs": ["#item"], "closed": true]).kind == .union(["#item"], closed: true))
    }

    @Test
    func `reads a call with its descriptions`() throws {
        let value: IETF.RFC.`8259`.Value = [
            "main": [
                "type": "procedure", "description": "Sends.",
                "input": ["encoding": "application/json", "description": "A note.", "schema": ["type": "token"]],
                "errors": [["name": "Full", "description": "No room."]],
            ]
        ]
        let input = Bluesky.Lexicon.Body(encoding: "application/json", description: "A note.", schema: .init(.token))
        let refusal = Bluesky.Lexicon.Refusal("Full", description: "No room.")
        let call = Bluesky.Lexicon.Call(description: "Sends.", input: input, errors: [refusal])
        #expect(try Self.document(value).definitions == [Bluesky.Lexicon.Entry("main", .procedure(call))])
    }

    @Test
    func `reads a subscription, a permission set and a record`() throws {
        let record: IETF.RFC.`8259`.Value = ["type": "token", "description": "Inner."]
        let document = try Bluesky.Lexicon.Document([
            "lexicon": 1, "id": "com.example.note", "description": "Notes.",
            "defs": [
                "watch": ["type": "subscription"],
                "all": ["type": "permission-set"],
                "own": ["type": "record", "description": "Outer.", "record": record],
                "inner": ["type": "record", "record": record],
            ],
        ])
        let outer = Bluesky.Lexicon.Schema(.token, description: "Outer.")
        let inner = Bluesky.Lexicon.Schema(.token, description: "Inner.")
        let definitions: [Bluesky.Lexicon.Entry] = [
            .init("watch", .subscription(.init())),
            .init("all", .permissions),
            .init("own", .record(outer)),
            .init("inner", .record(inner)),
        ]
        #expect(document == Bluesky.Lexicon.Document(id: "com.example.note", description: "Notes.", definitions: definitions))
    }

    @Test(
        arguments: [
            (["type": "object", "properties": 1], .unexpected(at: "com.example.note#main/properties")),
            (["type": "object", "required": 1], .unexpected(at: "com.example.note#main/required")),
            (["type": "object", "required": [1]], .unexpected(at: "com.example.note#main/required")),
            (["type": "object", "properties": ["a": 1]], .unexpected(at: "com.example.note#main/properties/a")),
            (["type": "boolean", "default": 1], .unexpected(at: "com.example.note#main/default")),
            (["type": "integer", "minimum": "1"], .unexpected(at: "com.example.note#main/minimum")),
            (["type": "integer", "minimum": 1.5], .unexpected(at: "com.example.note#main/minimum")),
            (["type": "integer", "enum": ["1"]], .unexpected(at: "com.example.note#main/enum")),
            (["type": "integer", "enum": [1.5]], .unexpected(at: "com.example.note#main/enum")),
            (["type": "string", "maxLength": -1], .unexpected(at: "com.example.note#main/maxLength")),
            (["type": 1], .unexpected(at: "com.example.note#main/type")),
            ([:], .missing("type", at: "com.example.note#main")),
            (["type": "array"], .missing("items", at: "com.example.note#main")),
            (["type": "tuple"], .unsupported("tuple", at: "com.example.note#main")),
        ] as [(IETF.RFC.`8259`.Value, Bluesky.Lexicon.Error)]
    )
    func `names what is wrong and where`(definition: IETF.RFC.`8259`.Value, error: Bluesky.Lexicon.Error) {
        #expect(throws: error) { try Self.document(["main": definition]) }
    }

    @Test
    func `an error reads as a place and what is wrong there`() {
        #expect(Bluesky.Lexicon.Error.missing("id", at: "#").description == "#: id is missing")
        #expect(Bluesky.Lexicon.Error.unexpected(at: "#/id").description == "#/id: a value of another kind stands here")
        #expect(Bluesky.Lexicon.Error.unsupported("tuple", at: "a#b").description == "a#b: the type tuple is not one Lexicon defines")
    }
}
