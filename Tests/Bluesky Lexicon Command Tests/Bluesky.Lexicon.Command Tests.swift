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
    }
#endif
