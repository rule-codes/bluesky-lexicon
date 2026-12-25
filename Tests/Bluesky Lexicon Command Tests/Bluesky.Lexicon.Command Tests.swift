#if Command
    import Testing

    import Bluesky_Lexicon_Command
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
    }
#endif
