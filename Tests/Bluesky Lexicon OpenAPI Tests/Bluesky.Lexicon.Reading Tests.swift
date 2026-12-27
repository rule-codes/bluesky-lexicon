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
    }
#endif
