// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "bluesky-lexicon",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Bluesky Lexicon", targets: ["Bluesky Lexicon"]),
        .library(name: "Bluesky Lexicon OpenAPI", targets: ["Bluesky Lexicon OpenAPI"]),
        .library(name: "Bluesky Lexicon Command", targets: ["Bluesky Lexicon Command"]),
    ],
    traits: [
        .trait(
            name: "OpenAPI",
            description: "Bluesky Lexicon OpenAPI: lexicons as one OpenAPI description, from which a client is generated"
        ),
        .trait(
            name: "Command",
            description: "Bluesky Lexicon Command: the command that writes the OpenAPI description of a folder of lexicons",
            enabledTraits: ["OpenAPI"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/bluesky-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/openapi", branch: "main"),
        .package(url: "https://github.com/rule-codes/command", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Bluesky Lexicon",
            dependencies: [
                .product(name: "Bluesky", package: "bluesky-publications"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "Bluesky Lexicon OpenAPI",
            dependencies: [
                .target(name: "Bluesky Lexicon"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "OpenAPI", package: "openapi"),
            ]
        ),
        .target(
            name: "Bluesky Lexicon Command",
            dependencies: [
                .target(name: "Bluesky Lexicon OpenAPI"),
                .product(name: "Command", package: "command", condition: .when(traits: ["Command"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Command"])),
            ]
        ),
        .testTarget(
            name: "Bluesky Lexicon Tests",
            dependencies: [
                .target(name: "Bluesky Lexicon")
            ]
        ),
        .testTarget(
            name: "Bluesky Lexicon OpenAPI Tests",
            dependencies: [
                .target(name: "Bluesky Lexicon OpenAPI")
            ]
        ),
        .testTarget(
            name: "Bluesky Lexicon Command Tests",
            dependencies: [
                .target(name: "Bluesky Lexicon Command"),
                .product(name: "Command", package: "command", condition: .when(traits: ["Command"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Command"])),
                .product(name: "File System Test Support", package: "file-system", condition: .when(traits: ["Command"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Command"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
