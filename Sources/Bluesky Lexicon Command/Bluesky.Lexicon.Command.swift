#if Command
    public import Bluesky_Lexicon_OpenAPI
    public import Command
    import File_System

    extension Bluesky.Lexicon {

        public struct Command: Sendable, Hashable, Command::Command.`Protocol` {

            public var lexicons: String

            public var description: String

            public init(
                lexicons: String = "Tests/Fixtures/lexicons",
                description: String = "Tests/Fixtures/openapi.json"
            ) {
                self.lexicons = lexicons
                self.description = description
            }
        }
    }

    extension Bluesky.Lexicon.Command {

        public static func main() async -> Never {
            await Command::Command.main(Self.self, initial: Self())
        }

        public static var configuration: Command::Command.Configuration {
            .init(
                name: "lexicon",
                abstract: "Write the OpenAPI description of a folder of lexicons, and name what it leaves unread."
            )
        }

        public static var schema: Command::Command.Schema.Definition<Self> {
            .init {
                Command::Command.Option(
                    \.lexicons,
                    name: .long(.literal("lexicons")),
                    placeholder: "folder",
                    help: .init(abstract: "The vendor's lexicons, as published (default: Tests/Fixtures/lexicons).")
                )
                Command::Command.Option(
                    \.description,
                    name: .long(.literal("description")),
                    placeholder: "file",
                    help: .init(abstract: "The description that is written (default: Tests/Fixtures/openapi.json).")
                )
            }
        }

        public mutating func run() async throws(Bluesky.Lexicon.Command.Error) {
            let reading = try Self.reading(of: lexicons)
            let options = IETF.RFC.`8259`.Encode.Options(prettyPrint: true)
            let text = String(
                decoding: IETF.RFC.`8259`.Encode.encode(reading.document.value, options: options),
                as: UTF8.self
            )
            do {
                try File(try File.Path(description)).write.atomic(text + "\n")
            } catch {
                throw .file(description, error)
            }
            print("\(reading.queries.count) queries and \(reading.procedures.count) procedures")
            for name in reading.unread { print("unread subscription: \(name)") }
        }

        public static func reading(
            of folder: String
        ) throws(Bluesky.Lexicon.Command.Error) -> Bluesky.Lexicon.Reading {
            var files: [File] = []
            do {
                let directory = File.Directory(try File.Path(folder))
                try directory.walk.files { file in
                    if file.extension == "json" { files.append(file) }
                    return .continue
                }
            } catch {
                throw .file(folder, error)
            }
            var documents: [Bluesky.Lexicon.Document] = []
            for file in files {
                let value: IETF.RFC.`8259`.Value
                do {
                    value = try IETF.RFC.`8259`.Decode.parse(try file.read.bytes())
                } catch {
                    throw .file(String(file.path), error)
                }
                do throws(Bluesky.Lexicon.Error) {
                    documents.append(try Bluesky.Lexicon.Document(value))
                } catch {
                    throw .lexicon(String(file.path), error)
                }
            }
            do throws(Bluesky.Lexicon.Reading.Error) {
                return try Bluesky.Lexicon.Reading(documents)
            } catch {
                throw .reading(error)
            }
        }
    }
#endif
