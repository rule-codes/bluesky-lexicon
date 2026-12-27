#if OpenAPI
    import Testing

    import Bluesky_Lexicon_OpenAPI

    @Suite
    struct `Bluesky.Lexicon.Reading Tests` {
        static func lexicon(_ id: String, _ definitions: IETF.RFC.`8259`.Value) throws -> Bluesky.Lexicon.Document {
            try Bluesky.Lexicon.Document(["lexicon": 1, "id": .string(id), "defs": definitions])
        }

        static func lexicons() throws -> [Bluesky.Lexicon.Document] {
            [
                try lexicon(
                    "com.example.getNote",
                    [
                        "main": [
                            "type": "query",
                            "parameters": [
                                "type": "params",
                                "properties": ["sort": ["type": "string", "knownValues": ["new", "old"]]],
                            ],
                            "output": [
                                "encoding": "application/json",
                                "schema": [
                                    "type": "object",
                                    "required": ["embed"],
                                    "nullable": ["embed"],
                                    "properties": ["embed": ["type": "union", "refs": ["com.example.defs#image", "#link"]]],
                                ],
                            ],
                        ],
                        "link": ["type": "object", "properties": ["uri": ["type": "string"]]],
                    ]
                ),
                try lexicon("com.example.defs", ["image": ["type": "object", "properties": ["alt": ["type": "string"]]]]),
                try lexicon(
                    "com.example.upload",
                    ["main": ["type": "procedure", "input": ["encoding": "*/*"], "output": ["encoding": "application/jsonl"]]]
                ),
                try lexicon("com.example.subscribe", ["main": ["type": "subscription"]]),
            ]
        }

        static func schema(_ reading: Bluesky.Lexicon.Reading, _ name: String) -> IETF.RFC.`8259`.Value? {
            reading.document.value["components"]?["schemas"]?[name]
        }

        @Test
        func `counts queries and procedures and names each unread subscription`() throws {
            let reading = try Bluesky.Lexicon.Reading(try Self.lexicons())
            #expect(reading.queries == ["com.example.getNote"])
            #expect(reading.procedures == ["com.example.upload"])
            #expect(reading.unread == ["com.example.subscribe"])
            #expect(reading.document.paths?.items.names.count == 2)
        }

        @Test
        func `writes $type on each member of a union`() throws {
            let reading = try Bluesky.Lexicon.Reading(try Self.lexicons())
            let image = Self.schema(reading, "com.example.defs.image")
            #expect(image?["properties"]?["$type"]?["const"] == "com.example.defs#image")
            let link = Self.schema(reading, "com.example.getNote.link")
            #expect(link?["properties"]?["$type"]?["const"] == "com.example.getNote#link")
            #expect(link?["required"] == ["$type"])
        }

        @Test
        func `gives a member that is also used alone a second schema with the tag`() throws {
            let lexicon = try Self.lexicon(
                "com.example.defs",
                [
                    "note": ["type": "object"],
                    "page": [
                        "type": "object",
                        "properties": [
                            "first": ["type": "ref", "ref": "#note"],
                            "any": ["type": "union", "refs": ["#note"]],
                        ],
                    ],
                ]
            )
            let reading = try Bluesky.Lexicon.Reading([lexicon])
            #expect(Self.schema(reading, "com.example.defs.note")?["properties"]?["$type"] == nil)
            #expect(Self.schema(reading, "com.example.defs.note.member")?["required"] == ["$type"])
            let page = Self.schema(reading, "com.example.defs.page")
            #expect(page?["properties"]?["first"]?["$ref"] == "#/components/schemas/com.example.defs.note")
            #expect(
                page?["properties"]?["any"]?["oneOf"]?.array?.first?["$ref"]
                    == "#/components/schemas/com.example.defs.note.member"
            )
        }

        @Test
        func `gives a record its own name as $type, alone and in a union, as one schema`() throws {
            let lexicons = [
                try Self.lexicon(
                    "com.example.post",
                    ["main": ["type": "record", "record": ["type": "object", "required": ["text"], "properties": ["text": ["type": "string"]]]]]
                ),
                try Self.lexicon(
                    "com.example.defs",
                    [
                        "page": [
                            "type": "object",
                            "properties": [
                                "first": ["type": "ref", "ref": "com.example.post"],
                                "any": ["type": "union", "refs": ["com.example.post"]],
                            ],
                        ]
                    ]
                ),
            ]
            let reading = try Bluesky.Lexicon.Reading(lexicons)
            let post = Self.schema(reading, "com.example.post")
            #expect(post?["properties"]?["$type"]?["const"] == "com.example.post")
            #expect(post?["required"] == ["$type", "text"])
            #expect(Self.schema(reading, "com.example.post.member") == nil)
            let page = Self.schema(reading, "com.example.defs.page")
            #expect(page?["properties"]?["first"]?["$ref"] == "#/components/schemas/com.example.post")
            #expect(page?["properties"]?["any"]?["oneOf"]?.array?.first?["$ref"] == "#/components/schemas/com.example.post")
        }

        @Test
        func `passes on the format of a text, a link's included`() throws {
            let lexicon = try Self.lexicon(
                "com.example.defs",
                [
                    "item": [
                        "type": "object",
                        "properties": [
                            "who": ["type": "string", "format": "did"],
                            "when": ["type": "string", "format": "datetime"],
                            "what": ["type": "cid-link"],
                        ],
                    ]
                ]
            )
            let item = Self.schema(try Bluesky.Lexicon.Reading([lexicon]), "com.example.defs.item")
            #expect(item?["properties"]?["who"]?["format"] == "did")
            #expect(item?["properties"]?["when"]?["format"] == "date-time")
            #expect(item?["properties"]?["what"]?["properties"]?["$link"]?["format"] == "cid")
        }

        @Test
        func `keeps known values open in a reply and drops them from a parameter`() throws {
            let reading = try Bluesky.Lexicon.Reading(try Self.lexicons())
            let operation = reading.document.value["paths"]?["/xrpc/com.example.getNote"]?["get"]
            let parameter = operation?["parameters"]?.array?.first
            #expect(parameter?["schema"]?["enum"] == nil)
            #expect(parameter?["schema"]?["x-knownValues"] == ["new", "old"])
        }

        @Test
        func `gives a body that is not JSON a media type a client can send or read`() throws {
            let reading = try Bluesky.Lexicon.Reading(try Self.lexicons())
            let operation = reading.document.value["paths"]?["/xrpc/com.example.upload"]?["post"]
            #expect(operation?["requestBody"]?["content"]?["application/octet-stream"] != nil)
            #expect(operation?["responses"]?["200"]?["content"]?["text/jsonl"] != nil)
        }

        @Test
        func `writes the bounds, choices and default of an integer`() throws {
            let lexicon = try Self.lexicon(
                "com.example.defs",
                ["size": ["type": "integer", "minimum": 1, "maximum": 9, "default": 3, "const": 3, "enum": [3, 5]]]
            )
            let size = Self.schema(try Bluesky.Lexicon.Reading([lexicon]), "com.example.defs.size")
            #expect(size?["minimum"] == 1)
            #expect(size?["maximum"] == 9)
            #expect(size?["default"] == 3)
            #expect(size?["const"] == 3)
            #expect(size?["enum"] == [3, 5])
        }

        @Test
        func `writes the choices of a text and the object a blob is sent as`() throws {
            let lexicon = try Self.lexicon(
                "com.example.defs",
                [
                    "sort": ["type": "string", "enum": ["new", "old"]],
                    "file": ["type": "blob"],
                ]
            )
            let reading = try Bluesky.Lexicon.Reading([lexicon])
            #expect(Self.schema(reading, "com.example.defs.sort")?["enum"] == ["new", "old"])
            let file = Self.schema(reading, "com.example.defs.file")
            #expect(file?["required"] == ["$type", "ref", "mimeType", "size"])
            #expect(file?["properties"]?["$type"]?["const"] == "blob")
            #expect(file?["properties"]?["ref"]?["properties"]?["$link"]?["format"] == "cid")
        }

        @Test
        func `lists the errors a query names`() throws {
            let lexicon = try Self.lexicon(
                "com.example.getNote",
                ["main": ["type": "query", "errors": [["name": "NotFound", "description": "No note."]]]]
            )
            let reading = try Bluesky.Lexicon.Reading([lexicon])
            let errors = reading.document.value["paths"]?["/xrpc/com.example.getNote"]?["get"]?["x-errors"]
            #expect(errors == [["name": "NotFound", "description": "No note."]])
        }

        @Test
        func `refuses a reference that no lexicon defines`() throws {
            let lexicon = try Self.lexicon(
                "com.example.note",
                ["main": ["type": "object", "properties": ["a": ["type": "ref", "ref": "com.example.gone"]]]]
            )
            #expect(throws: (any Swift.Error).self) { try Bluesky.Lexicon.Reading([lexicon]) }
        }

        @Test(arguments: [
            ("com.example.defs", "com.example.defs"),
            ("com.example.defs#main", "com.example.defs"),
            ("com.example.defs#item", "com.example.defs.item"),
            ("#item", "com.example.note.item"),
            ("#main", "com.example.note"),
        ])
        func `reads a reference as a lexicon and a name in it`(reference: String, key: String) throws {
            let types: IETF.RFC.`8259`.Value = ["main": ["type": "token"], "item": ["type": "token"]]
            let user = try Self.lexicon(
                "com.example.note",
                ["main": ["type": "token"], "item": ["type": "token"], "user": ["type": "ref", "ref": .string(reference)]]
            )
            let reading = try Bluesky.Lexicon.Reading([user, try Self.lexicon("com.example.defs", types)])
            #expect(Self.schema(reading, "com.example.note.user") == ["$ref": .string("#/components/schemas/\(key)")])
        }

        @Test(arguments: ["", "#", "#gone", "com.example.gone", "com.example.note#", "##"])
        func `names a reference that no lexicon defines`(reference: String) throws {
            let lexicon = try Self.lexicon("com.example.note", ["user": ["type": "ref", "ref": .string(reference)]])
            #expect(throws: Bluesky.Lexicon.Reading.Error.unresolved(reference, in: "com.example.note")) {
                try Bluesky.Lexicon.Reading([lexicon])
            }
        }

        @Test
        func `refuses two schemas of one name`() throws {
            let lexicon = try Self.lexicon("com.example.note", ["main": ["type": "token"]])
            #expect(throws: Bluesky.Lexicon.Reading.Error.duplicate("com.example.note")) {
                try Bluesky.Lexicon.Reading([lexicon, lexicon])
            }
        }

        @Test
        func `refuses a schema that has the name of a member's second schema`() throws {
            let lexicon = try Self.lexicon(
                "com.example.defs",
                [
                    "note": ["type": "object"],
                    "note.member": ["type": "token"],
                    "first": ["type": "ref", "ref": "#note"],
                    "any": ["type": "union", "refs": ["#note"]],
                ]
            )
            #expect(throws: Bluesky.Lexicon.Reading.Error.duplicate("com.example.defs.note.member")) {
                try Bluesky.Lexicon.Reading([lexicon])
            }
        }

        @Test
        func `passes on why OpenAPI refuses the description`() throws {
            let lexicon = try Self.lexicon("com example", ["main": ["type": "token"], "user": ["type": "ref", "ref": "#main"]])
            let error = #expect(throws: Bluesky.Lexicon.Reading.Error.self) { try Bluesky.Lexicon.Reading([lexicon]) }
            guard case .description = error else {
                Issue.record("not a refused description")
                return
            }
        }

        @Test
        func `writes nothing for a permission set`() throws {
            let reading = try Bluesky.Lexicon.Reading([try Self.lexicon("com.example.all", ["main": ["type": "permission-set"]])])
            #expect(reading.document.value["paths"] == [:])
            #expect(reading.document.value["components"]?["schemas"] == [:])
            #expect(reading.unread.isEmpty)
        }

        @Test
        func `orders the calls by the names of their lexicons`() throws {
            let reading = try Bluesky.Lexicon.Reading([
                try Self.lexicon("com.example.b", ["main": ["type": "query"]]),
                try Self.lexicon("com.example.a", ["main": ["type": "query"]]),
            ])
            #expect(reading.queries == ["com.example.a", "com.example.b"])
        }

        @Test
        func `writes a call in full`() throws {
            let lexicon = try Self.lexicon(
                "com.example.send",
                [
                    "main": [
                        "type": "procedure", "description": "Sends.",
                        "parameters": [
                            "type": "params", "required": ["to"],
                            "properties": ["to": ["type": "string", "description": "Who."], "dry": ["type": "boolean"]],
                        ],
                        "input": ["encoding": "application/json", "description": "A note.", "schema": ["type": "unknown"]],
                        "output": ["encoding": "*/*", "description": "Sent."],
                        "errors": [["name": "Full"]],
                    ]
                ]
            )
            let reading = try Bluesky.Lexicon.Reading([lexicon])
            let expected: IETF.RFC.`8259`.Value = [
                "openapi": "3.1.0",
                "info": ["title": "AT Protocol Lexicon", "version": "1"],
                "paths": [
                    "/xrpc/com.example.send": [
                        "post": [
                            "description": "Sends.",
                            "operationId": "com.example.send",
                            "parameters": [
                                [
                                    "name": "to", "in": "query", "description": "Who.", "required": true,
                                    "style": "form", "explode": true,
                                    "schema": ["type": "string", "description": "Who."],
                                ],
                                [
                                    "name": "dry", "in": "query", "required": false,
                                    "style": "form", "explode": true,
                                    "schema": ["type": "boolean"],
                                ],
                            ],
                            "requestBody": [
                                "description": "A note.",
                                "content": ["application/json": ["schema": ["type": "object"]]],
                                "required": true,
                            ],
                            "responses": [
                                "200": [
                                    "description": "Sent.",
                                    "content": ["*/*": ["schema": ["type": "string", "format": "binary"]]],
                                ]
                            ],
                            "x-errors": [["name": "Full"]],
                        ]
                    ]
                ],
                "components": ["schemas": [:]],
            ]
            #expect(reading.document.value == expected)
        }

        @Test
        func `writes each kind of schema in full`() throws {
            let lexicon = try Self.lexicon(
                "com.example.defs",
                [
                    "main": ["type": "token", "description": "A mark."],
                    "mark": ["type": "token"],
                    "flag": ["type": "boolean", "default": true, "const": false],
                    "text": [
                        "type": "string", "default": "a", "const": "b", "knownValues": ["a", "b"],
                        "minLength": 1, "maxLength": 20, "maxGraphemes": 2,
                    ],
                    "both": ["type": "string", "enum": ["a"], "knownValues": ["b"]],
                    "bytes": ["type": "bytes"],
                    "list": ["type": "array", "items": ["type": "integer"], "minLength": 0, "maxLength": 5],
                    "none": ["type": "union", "refs": []],
                    "any": ["type": "array", "items": ["type": "union", "refs": ["#mark", "#tagged"]]],
                    "tagged": [
                        "type": "object", "required": ["a"], "nullable": ["a"],
                        "properties": ["$type": ["type": "string"], "a": ["type": "unknown"]],
                    ],
                ]
            )
            let reading = try Bluesky.Lexicon.Reading([lexicon])
            let expected: IETF.RFC.`8259`.Value = [
                "com.example.defs": ["type": "string", "description": "A mark.", "const": "com.example.defs"],
                "com.example.defs.mark": ["type": "string", "const": "com.example.defs#mark"],
                "com.example.defs.flag": ["type": "boolean", "default": true, "const": false],
                "com.example.defs.text": [
                    "type": "string", "minLength": 1, "maxLength": 20, "x-maxGraphemes": 2,
                    "default": "a", "const": "b", "enum": ["a", "b"], "x-knownValues": ["a", "b"],
                ],
                "com.example.defs.both": ["type": "string", "enum": ["a"], "x-knownValues": ["b"]],
                "com.example.defs.bytes": [
                    "type": "object",
                    "properties": ["$bytes": ["type": "string", "format": "byte"]],
                    "required": ["$bytes"],
                ],
                "com.example.defs.list": ["type": "array", "items": ["type": "integer"], "minItems": 0, "maxItems": 5],
                "com.example.defs.none": ["type": "object"],
                "com.example.defs.any": [
                    "type": "array",
                    "items": [
                        "oneOf": [
                            ["$ref": "#/components/schemas/com.example.defs.mark"],
                            ["$ref": "#/components/schemas/com.example.defs.tagged"],
                        ]
                    ],
                ],
                "com.example.defs.tagged": [
                    "type": "object",
                    "properties": [
                        "$type": ["type": "string", "const": "com.example.defs#tagged"],
                        "a": ["anyOf": [["type": "object"], ["type": "null"]]],
                    ],
                    "required": ["$type", "a"],
                ],
            ]
            #expect(reading.document.value["components"]?["schemas"] == expected)
        }
    }
#endif
