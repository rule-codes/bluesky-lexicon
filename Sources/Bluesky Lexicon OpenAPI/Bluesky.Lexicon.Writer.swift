#if OpenAPI
    import Bluesky_Lexicon
    import Cardinal
    import OpenAPI

    extension Bluesky.Lexicon {

        struct Writer {

            let lexicons: [Bluesky.Lexicon.Document]

            let keys: Set<String>

            let records: Set<String>

            var tagged: Set<String> = []

            var untagged: Set<String> = []

            var paths = IETF.RFC.`8259`.Object()

            var schemas = IETF.RFC.`8259`.Object()

            var queries: [String] = []

            var procedures: [String] = []

            var unread: [String] = []
        }
    }

    extension Bluesky.Lexicon.Writer {

        init(_ lexicons: [Bluesky.Lexicon.Document]) throws(Bluesky.Lexicon.Reading.Error) {
            let lexicons = lexicons.sorted { $0.id < $1.id }
            var keys: Set<String> = []
            var records: Set<String> = []
            for lexicon in lexicons {
                for entry in lexicon.definitions {
                    switch entry.definition {
                    case .schema, .record:
                        let key = Self.key(lexicon.id, entry.name)
                        guard keys.insert(key).inserted else { throw .duplicate(key) }
                        if case .record = entry.definition { records.insert(key) }

                    case .query, .procedure, .subscription, .permissions:
                        break
                    }
                }
            }
            self.init(lexicons: lexicons, keys: keys, records: records)
        }

        static func key(_ lexicon: String, _ name: String) -> String {
            name == "main" ? lexicon : "\(lexicon).\(name)"
        }

        func target(_ reference: String, in lexicon: String) throws(Bluesky.Lexicon.Reading.Error) -> (key: String, tag: String) {
            let document = reference.prefix { $0 != "#" }
            let fragment = reference.drop { $0 != "#" }
            let owner = document.isEmpty ? lexicon : String(document)
            let name = fragment.isEmpty ? "main" : String(fragment.dropFirst().prefix { $0 != "#" })
            let key = Self.key(owner, name)
            guard keys.contains(key) else { throw .unresolved(reference, in: lexicon) }
            return (key, name == "main" ? owner : "\(owner)#\(name)")
        }

        mutating func write() throws(Bluesky.Lexicon.Reading.Error) {
            for lexicon in lexicons {
                for entry in lexicon.definitions { try tag(entry.definition, in: lexicon.id) }
            }
            for lexicon in lexicons {
                for entry in lexicon.definitions { try write(entry, of: lexicon) }
            }
        }

        private mutating func tag(_ definition: Bluesky.Lexicon.Definition, in lexicon: String) throws(Bluesky.Lexicon.Reading.Error) {
            switch definition {
            case .query(let call), .procedure(let call):
                for body in [call.input, call.output] {
                    if let schema = body?.schema { try tag(schema, in: lexicon) }
                }

            case .record(let schema), .schema(let schema):
                try tag(schema, in: lexicon)

            case .subscription, .permissions:
                break
            }
        }

        private mutating func tag(_ schema: Bluesky.Lexicon.Schema, in lexicon: String) throws(Bluesky.Lexicon.Reading.Error) {
            switch schema.kind {
            case .union(let references, _):
                for reference in references { tagged.insert(try target(reference, in: lexicon).key) }

            case .array(let items, _, _):
                try tag(items, in: lexicon)

            case .object(let object):
                for property in object.properties { try tag(property.schema, in: lexicon) }

            case .reference(let reference):
                untagged.insert(try target(reference, in: lexicon).key)

            case .boolean, .integer, .string, .bytes, .link, .blob, .token, .unknown:
                break
            }
        }

        private mutating func write(
            _ entry: Bluesky.Lexicon.Entry,
            of lexicon: Bluesky.Lexicon.Document
        ) throws(Bluesky.Lexicon.Reading.Error) {
            switch entry.definition {
            case .query(let call):
                try write(call, "get", of: lexicon.id)
                queries.append(lexicon.id)

            case .procedure(let call):
                try write(call, "post", of: lexicon.id)
                procedures.append(lexicon.id)

            case .subscription:
                unread.append(lexicon.id)

            case .record(let schema), .schema(let schema):
                let key = Self.key(lexicon.id, entry.name)
                var written = try self.schema(schema, in: lexicon.id)
                if case .token = schema.kind {
                    written["const"] = .string(Self.tag(lexicon.id, entry.name))
                }
                if records.contains(key), case .object = schema.kind {
                    schemas[key] = .object(Self.tagged(written, Self.tag(lexicon.id, entry.name)))
                } else if tagged.contains(key), case .object = schema.kind {
                    let member = member(key)
                    if member != key {
                        guard !keys.contains(member) else { throw .duplicate(member) }
                        schemas[key] = .object(written)
                    }
                    schemas[member] = .object(Self.tagged(written, Self.tag(lexicon.id, entry.name)))
                } else {
                    schemas[key] = .object(written)
                }

            case .permissions:
                break
            }
        }

        private static func tag(_ lexicon: String, _ name: String) -> String {
            name == "main" ? lexicon : "\(lexicon)#\(name)"
        }

        private func member(_ key: String) -> String {
            untagged.contains(key) && !records.contains(key) ? "\(key).member" : key
        }

        private static func tagged(_ schema: IETF.RFC.`8259`.Object, _ tag: String) -> IETF.RFC.`8259`.Object {
            var type = IETF.RFC.`8259`.Object()
            type["type"] = "string"
            type["const"] = .string(tag)
            var properties = IETF.RFC.`8259`.Object([(key: "$type", value: .object(type))])
            if let written = schema["properties"]?.object {
                for (name, value) in written where name != "$type" { properties[name] = value }
            }
            var required: [IETF.RFC.`8259`.Value] = ["$type"]
            required += schema["required"]?.array.map(Array.init) ?? []
            var schema = schema
            schema["properties"] = .object(properties)
            schema["required"] = .array(.init(required))
            return schema
        }
    }

    extension Bluesky.Lexicon.Writer {

        mutating func write(_ call: Bluesky.Lexicon.Call, _ method: String, of lexicon: String) throws(Bluesky.Lexicon.Reading.Error) {
            var operation = IETF.RFC.`8259`.Object()
            operation["operationId"] = .string(lexicon)
            if let description = call.description { operation["description"] = .string(description) }
            if let parameters = call.parameters {
                operation["parameters"] = .array(.init(try query(parameters, in: lexicon)))
            }
            if let input = call.input {
                var body = IETF.RFC.`8259`.Object()
                body["required"] = true
                if let description = input.description { body["description"] = .string(description) }
                body["content"] = .object(try content(input, of: "requestBody", in: lexicon))
                operation["requestBody"] = .object(body)
            }
            var response = IETF.RFC.`8259`.Object()
            response["description"] = .string(call.output?.description ?? "OK")
            if let output = call.output {
                response["content"] = .object(try content(output, of: "response", in: lexicon))
            }
            var responses = IETF.RFC.`8259`.Object()
            responses["200"] = .object(response)
            operation["responses"] = .object(responses)
            if !call.errors.isEmpty {
                operation["x-errors"] = .array(
                    .init(
                        call.errors.map { refusal in
                            var error = IETF.RFC.`8259`.Object()
                            error["name"] = .string(refusal.name)
                            if let description = refusal.description { error["description"] = .string(description) }
                            return .object(error)
                        }
                    )
                )
            }
            var item = IETF.RFC.`8259`.Object()
            item[method] = .object(operation)
            paths["/xrpc/\(lexicon)"] = .object(item)
        }

        private func query(
            _ parameters: Bluesky.Lexicon.Schema.Object,
            in lexicon: String
        ) throws(Bluesky.Lexicon.Reading.Error) -> [IETF.RFC.`8259`.Value] {
            var written: [IETF.RFC.`8259`.Value] = []
            for property in parameters.properties {
                var parameter = IETF.RFC.`8259`.Object()
                parameter["name"] = .string(property.name)
                parameter["in"] = "query"
                parameter["required"] = .bool(parameters.required.contains(property.name))
                if let description = property.schema.description { parameter["description"] = .string(description) }
                parameter["style"] = "form"
                parameter["explode"] = true
                parameter["schema"] = .object(try schema(property.schema, in: lexicon, open: false))
                written.append(.object(parameter))
            }
            return written
        }

        private func content(
            _ body: Bluesky.Lexicon.Body,
            of place: String,
            in lexicon: String
        ) throws(Bluesky.Lexicon.Reading.Error) -> IETF.RFC.`8259`.Object {
            var encoding = body.encoding
            var media = IETF.RFC.`8259`.Object()
            if encoding == "application/json" {
                if let schema = body.schema { media["schema"] = .object(try self.schema(schema, in: lexicon)) }
            } else {
                var schema = IETF.RFC.`8259`.Object()
                schema["type"] = "string"
                schema["format"] = "binary"
                if encoding == "application/jsonl" {
                    encoding = "text/jsonl"
                    schema["format"] = nil
                } else if encoding == "*/*", place == "requestBody" {
                    encoding = "application/octet-stream"
                }
                media["schema"] = .object(schema)
            }
            var content = IETF.RFC.`8259`.Object()
            content[encoding] = .object(media)
            return content
        }
    }

    extension Bluesky.Lexicon.Writer {

        func schema(
            _ schema: Bluesky.Lexicon.Schema,
            in lexicon: String,
            open: Bool = true
        ) throws(Bluesky.Lexicon.Reading.Error) -> IETF.RFC.`8259`.Object {
            var written = try kind(schema.kind, in: lexicon, open: open)
            if let description = schema.description { written["description"] = .string(description) }
            return written
        }

        private func kind(
            _ kind: Bluesky.Lexicon.Schema.Kind,
            in lexicon: String,
            open: Bool
        ) throws(Bluesky.Lexicon.Reading.Error) -> IETF.RFC.`8259`.Object {
            var written = IETF.RFC.`8259`.Object()
            switch kind {
            case .boolean(let flag):
                written["type"] = "boolean"
                if let value = flag.fallback { written["default"] = .bool(value) }
                if let value = flag.constant { written["const"] = .bool(value) }

            case .integer(let integer):
                written["type"] = "integer"
                Self.put(integer.minimum, "minimum", &written)
                Self.put(integer.maximum, "maximum", &written)
                Self.put(integer.fallback, "default", &written)
                Self.put(integer.constant, "const", &written)
                if !integer.values.isEmpty {
                    written["enum"] = .array(.init(integer.values.map { .number($0) }))
                }

            case .string(let text):
                written = Self.text(text, open: open)

            case .bytes:
                written = Self.wrapper("$bytes", format: "byte")

            case .link:
                written = Self.wrapper("$link", format: "cid")

            case .blob:
                written = Self.blob()

            case .array(let items, let minimum, let maximum):
                written["type"] = "array"
                written["items"] = .object(try schema(items, in: lexicon, open: open))
                Self.put(minimum, "minItems", &written)
                Self.put(maximum, "maxItems", &written)

            case .object(let object):
                written = try self.object(object, in: lexicon)

            case .token:
                written["type"] = "string"

            case .reference(let reference):
                written["$ref"] = .string(Self.reference(try target(reference, in: lexicon).key))

            case .union(let references, _):
                guard !references.isEmpty else {
                    written["type"] = "object"
                    break
                }
                var members: [IETF.RFC.`8259`.Value] = []
                for reference in references {
                    var member = IETF.RFC.`8259`.Object()
                    let key = try target(reference, in: lexicon).key
                    member["$ref"] = .string(Self.reference(self.member(key)))
                    members.append(.object(member))
                }
                written["oneOf"] = .array(.init(members))

            case .unknown:
                written["type"] = "object"
            }
            return written
        }

        private func object(
            _ object: Bluesky.Lexicon.Schema.Object,
            in lexicon: String
        ) throws(Bluesky.Lexicon.Reading.Error) -> IETF.RFC.`8259`.Object {
            var properties = IETF.RFC.`8259`.Object()
            for property in object.properties {
                var schema = try schema(property.schema, in: lexicon)
                if object.nullable.contains(property.name) { schema = Self.nullable(schema) }
                properties[property.name] = .object(schema)
            }
            var written = IETF.RFC.`8259`.Object()
            written["type"] = "object"
            written["properties"] = .object(properties)
            if !object.required.isEmpty {
                written["required"] = .array(.init(object.required.map { .string($0) }))
            }
            return written
        }

        private static func nullable(_ schema: IETF.RFC.`8259`.Object) -> IETF.RFC.`8259`.Object {
            var null = IETF.RFC.`8259`.Object()
            null["type"] = "null"
            var written = IETF.RFC.`8259`.Object()
            written["anyOf"] = .array([.object(schema), .object(null)])
            return written
        }

        private static func reference(_ key: String) -> String { "#/components/schemas/\(key)" }

        private static func put(
            _ value: IETF.RFC.`8259`.Number?,
            _ name: String,
            _ object: inout IETF.RFC.`8259`.Object
        ) {
            if let value { object[name] = .number(value) }
        }

        private static func put(_ value: Cardinal?, _ name: String, _ object: inout IETF.RFC.`8259`.Object) {
            if let value { object[name] = .number(.init(UInt(value))) }
        }

        private static func text(_ text: Bluesky.Lexicon.Schema.Text, open: Bool) -> IETF.RFC.`8259`.Object {
            var written = IETF.RFC.`8259`.Object()
            written["type"] = "string"
            if let format = text.format { written["format"] = .string(format == "datetime" ? "date-time" : format) }
            put(text.minimum, "minLength", &written)
            put(text.maximum, "maxLength", &written)
            put(text.graphemes, "x-maxGraphemes", &written)
            if let value = text.fallback { written["default"] = .string(value) }
            if let value = text.constant { written["const"] = .string(value) }
            var values = text.values
            if values.isEmpty, open { values = text.known }
            if !values.isEmpty { written["enum"] = .array(.init(values.map { .string($0) })) }
            if !text.known.isEmpty { written["x-knownValues"] = .array(.init(text.known.map { .string($0) })) }
            return written
        }

        private static func wrapper(_ name: String, format: String) -> IETF.RFC.`8259`.Object {
            var text = IETF.RFC.`8259`.Object()
            text["type"] = "string"
            text["format"] = .string(format)
            var properties = IETF.RFC.`8259`.Object()
            properties[name] = .object(text)
            var written = IETF.RFC.`8259`.Object()
            written["type"] = "object"
            written["properties"] = .object(properties)
            written["required"] = .array([.string(name)])
            return written
        }

        private static func blob() -> IETF.RFC.`8259`.Object {
            var type = IETF.RFC.`8259`.Object()
            type["type"] = "string"
            type["const"] = "blob"
            var mime = IETF.RFC.`8259`.Object()
            mime["type"] = "string"
            var size = IETF.RFC.`8259`.Object()
            size["type"] = "integer"
            var properties = IETF.RFC.`8259`.Object()
            properties["$type"] = .object(type)
            properties["ref"] = .object(wrapper("$link", format: "cid"))
            properties["mimeType"] = .object(mime)
            properties["size"] = .object(size)
            var written = IETF.RFC.`8259`.Object()
            written["type"] = "object"
            written["properties"] = .object(properties)
            written["required"] = .array(["$type", "ref", "mimeType", "size"])
            return written
        }
    }
#endif
