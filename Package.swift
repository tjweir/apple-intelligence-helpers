// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "apple-intelligence-helpers",
    platforms: [
        .macOS(.v15)
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.5.0"),
    ],
    targets: [
        // Shared library with common utilities
        .target(
            name: "AIHelpers",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),

        // --- NaturalLanguage-based tools ---

        .executableTarget(
            name: "sentiment",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/sentiment"
        ),
        .executableTarget(
            name: "entities",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/entities"
        ),
        .executableTarget(
            name: "langid",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/langid"
        ),
        .executableTarget(
            name: "similar",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/similar"
        ),
        .executableTarget(
            name: "tokens",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/tokens"
        ),
        .executableTarget(
            name: "readability",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/readability"
        ),

        // --- FoundationModels-based tools ---

        .executableTarget(
            name: "summarize",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/summarize"
        ),
        .executableTarget(
            name: "tagit",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/tagit"
        ),
        .executableTarget(
            name: "rewrite",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/rewrite"
        ),
        .executableTarget(
            name: "classify",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/classify"
        ),
        .executableTarget(
            name: "proofread",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/proofread"
        ),
        .executableTarget(
            name: "extract",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/extract"
        ),
        .executableTarget(
            name: "qa",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/qa"
        ),
        .executableTarget(
            name: "translate",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/translate"
        ),
        .executableTarget(
            name: "simplify",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/simplify"
        ),
        .executableTarget(
            name: "title",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/title"
        ),
        .executableTarget(
            name: "outline",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/outline"
        ),
        .executableTarget(
            name: "action-items",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/action-items"
        ),
        .executableTarget(
            name: "expand",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/expand"
        ),
        .executableTarget(
            name: "words",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/words"
        ),
        .executableTarget(
            name: "diff",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/diff"
        ),
        .executableTarget(
            name: "transliterate",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/transliterate"
        ),
        .executableTarget(
            name: "ngrams",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/ngrams"
        ),
        .executableTarget(
            name: "grammar-check",
            dependencies: ["AIHelpers"],
            path: "Sources/Tools/grammar-check"
        ),

        // --- Tests ---

        .testTarget(
            name: "AIHelpersTests",
            dependencies: ["AIHelpers"],
            path: "Tests/AIHelpersTests"
        ),
    ]
)
