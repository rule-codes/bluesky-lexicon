# bluesky-lexicon

Not affiliated with or endorsed by Bluesky.

Use this package when you read Lexicon, the format in which Bluesky and the AT Protocol describe their API, or when you generate a client of an XRPC API from it.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/bluesky-lexicon", branch: "main")`
- `.product(name: "Bluesky Lexicon", package: "bluesky-lexicon")`
- `.product(name: "Bluesky Lexicon OpenAPI", package: "bluesky-lexicon")`, which needs `traits: ["OpenAPI"]` on the `.package` line
- `.product(name: "Bluesky Lexicon Command", package: "bluesky-lexicon")`, which needs `traits: ["Command"]`

## Products

- `Bluesky Lexicon` (library), a lexicon read as values
- `Bluesky Lexicon OpenAPI` (library), lexicons as one OpenAPI description, which `rule-codes/openapi` writes a client from
- `Bluesky Lexicon Command` (library), the command `Bluesky.Lexicon.Command.main()`, which writes that description from a folder of lexicons

## Traits

- `OpenAPI`
- `Command`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Editions

Reads Lexicon version 1. Subscriptions are read as values but left out of the OpenAPI description, and each is named. Permission sets are not read. A record's schema requires `$type` with its own name, so a generated record always sends it and checks it when read.

## Interface

### Bluesky_Lexicon

- `Bluesky.Lexicon` (enum)
- `Bluesky.Lexicon.Body` (struct)
- `Bluesky.Lexicon.Call` (struct)
- `Bluesky.Lexicon.Definition` (enum)
- `Bluesky.Lexicon.Document` (struct)
- `Bluesky.Lexicon.Entry` (struct)
- `Bluesky.Lexicon.Error` (enum)
- `Bluesky.Lexicon.Refusal` (struct)
- `Bluesky.Lexicon.Schema` (struct)
- `Bluesky.Lexicon.Schema.Flag` (struct)
- `Bluesky.Lexicon.Schema.Integer` (struct)
- `Bluesky.Lexicon.Schema.Kind` (enum)
- `Bluesky.Lexicon.Schema.Object` (struct)
- `Bluesky.Lexicon.Schema.Property` (struct)
- `Bluesky.Lexicon.Schema.Text` (struct)

### Bluesky_Lexicon_OpenAPI

- `Bluesky.Lexicon.Reading` (struct)
- `Bluesky.Lexicon.Reading.Error` (enum)

### Bluesky_Lexicon_Command

- `Bluesky.Lexicon.Command` (struct)
- `Bluesky.Lexicon.Command.Error` (enum)
