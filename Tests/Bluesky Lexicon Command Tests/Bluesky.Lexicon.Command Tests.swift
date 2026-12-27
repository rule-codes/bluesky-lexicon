#if Command
    import Testing

    import Bluesky_Lexicon_Command
    import Command
    import File_System
    import File_System_Test_Support

    @Suite
    struct `Bluesky.Lexicon.Command Tests` {
        @Test(.timeLimit(.minutes(1)))
        func `writes the description of a folder of lexicons`() async throws {
            try await File.Directory.temporary { (directory: File.Directory) async throws(any Swift.Error) in
                let root = String(directory.path)
                try File(try File.Path(root + "/note.json")).write.atomic(
                    #"{"lexicon":1,"id":"com.example.getNote","defs":{"main":{"type":"query"}}}"#
                )
                var command = Bluesky.Lexicon.Command(lexicons: root, description: "\(root)/out.openapi")
                try await command.run()
                let written = File(try File.Path(root + "/out.openapi"))
                #expect(written.stat.exists)
            }
        }

        @Test
        func `the command line names the folder that is read and the file that is written`() throws {
            let command = try Command::Command.parse(
                Bluesky.Lexicon.Command.self,
                from: ["--lexicons", "a", "--description", "b"],
                initial: Bluesky.Lexicon.Command()
            )
            #expect(command == Bluesky.Lexicon.Command(lexicons: "a", description: "b"))
            #expect(Bluesky.Lexicon.Command.configuration.name == "lexicon")
        }

        @Test
        func `a folder that cannot be read is named in the error`() async throws {
            try await File.Directory.temporary { (directory: File.Directory) async throws(any Swift.Error) in
                let gone = String(directory.path) + "/gone"
                let error = #expect(throws: Bluesky.Lexicon.Command.Error.self) {
                    try Bluesky.Lexicon.Command.reading(of: gone)
                }
                #expect(error?.description.hasPrefix("\(gone): ") == true)
            }
        }

        @Test(
            .timeLimit(.minutes(1)),
            arguments: [
                ("{", nil),
                (#"{"lexicon":1}"#, ": #: id is missing"),
                (#"{"lexicon":1,"id":"a","defs":{"main":{"type":"tuple"}}}"#, ": a#main: the type tuple is not one Lexicon defines"),
            ] as [(String, String?)]
        )
        func `names the file that is no lexicon`(text: String, reason: String?) async throws {
            try await File.Directory.temporary { (directory: File.Directory) async throws(any Swift.Error) in
                let path = String(directory.path) + "/note.json"
                try File(try File.Path(path)).write.atomic(text)
                let error = #expect(throws: Bluesky.Lexicon.Command.Error.self) {
                    try Bluesky.Lexicon.Command.reading(of: String(directory.path))
                }
                #expect(error?.description.hasPrefix(path + (reason ?? ": ")) == true)
            }
        }

        @Test
        func `says that lexicons do not fit together`() async throws {
            try await File.Directory.temporary { (directory: File.Directory) async throws(any Swift.Error) in
                try File(try File.Path(String(directory.path) + "/note.json")).write.atomic(
                    #"{"lexicon":1,"id":"a","defs":{"main":{"type":"ref","ref":"b"}}}"#
                )
                let error = #expect(throws: Bluesky.Lexicon.Command.Error.self) {
                    try Bluesky.Lexicon.Command.reading(of: String(directory.path))
                }
                #expect(error?.description.hasPrefix("the lexicons cannot be read together: ") == true)
            }
        }

        @Test
        func `names the description that cannot be written`() async throws {
            try await File.Directory.temporary { (directory: File.Directory) async throws(any Swift.Error) in
                let gone = String(directory.path) + "/gone/out.json"
                var command = Bluesky.Lexicon.Command(lexicons: String(directory.path), description: gone)
                let error = await #expect(throws: Bluesky.Lexicon.Command.Error.self) { try await command.run() }
                #expect(error?.description.hasPrefix("\(gone): ") == true)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `prints the calls it wrote and each subscription it left unread`() async throws {
            try await File.Directory.temporary { (directory: File.Directory) async throws(any Swift.Error) in
                let root = String(directory.path)
                try File(try File.Path(root + "/a.json")).write.atomic(
                    #"{"lexicon":1,"id":"a","defs":{"main":{"type":"query"}}}"#
                )
                try File(try File.Path(root + "/b.json")).write.atomic(
                    #"{"lexicon":1,"id":"b","defs":{"main":{"type":"subscription"}}}"#
                )
                try File(try File.Path(root + "/note.txt")).write.atomic("no lexicon")
                let result = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) { [root = root as String] () async throws(any Swift.Error) in
                    var command = Bluesky.Lexicon.Command(lexicons: root, description: "\(root)/out.openapi")
                    try await command.run()
                }
                let output = String(decoding: try #require(result).standardOutputContent, as: UTF8.self)
                #expect(output.contains("1 queries and 0 procedures\nunread subscription: b\n"))
                let written = try File(try File.Path(root + "/out.openapi")).read.bytes()
                let reading = try Bluesky.Lexicon.Command.reading(of: root)
                #expect(try IETF.RFC.`8259`.Decode.parse(written) == reading.document.value)
                let end: [UInt8] = [0x7D, 0x0A]
                #expect(written.suffix(2).elementsEqual(end.map { Byte($0) }))
            }
        }
    }
#endif
