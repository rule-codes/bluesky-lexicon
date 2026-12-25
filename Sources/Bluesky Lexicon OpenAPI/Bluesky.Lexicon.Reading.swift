#if OpenAPI
    public import Bluesky_Lexicon
    public import OpenAPI

    extension Bluesky.Lexicon {

        public struct Reading: Sendable, Hashable {

            public var document: OpenAPI.Document

            public var queries: [String]

            public var procedures: [String]

            public var unread: [String]

            public init(
                document: OpenAPI.Document,
                queries: [String],
                procedures: [String],
                unread: [String]
            ) {
                self.document = document
                self.queries = queries
                self.procedures = procedures
                self.unread = unread
            }
        }
    }

    extension Bluesky.Lexicon.Reading {

        public init(_ lexicons: [Bluesky.Lexicon.Document]) throws(Bluesky.Lexicon.Reading.Error) {
            var writer = try Bluesky.Lexicon.Writer(lexicons)
            try writer.write()
            var info = IETF.RFC.`8259`.Object()
            info["title"] = "AT Protocol Lexicon"
            info["version"] = "1"
            var root = IETF.RFC.`8259`.Object()
            root["openapi"] = "3.1.0"
            root["info"] = .object(info)
            root["paths"] = .object(writer.paths)
            var components = IETF.RFC.`8259`.Object()
            components["schemas"] = .object(writer.schemas)
            root["components"] = .object(components)
            let document: OpenAPI.Document
            do throws(OpenAPI.Error) {
                document = try OpenAPI.Document(.object(root))
            } catch {
                throw .description(error)
            }
            self.init(
                document: document,
                queries: writer.queries,
                procedures: writer.procedures,
                unread: writer.unread
            )
        }
    }
#endif
