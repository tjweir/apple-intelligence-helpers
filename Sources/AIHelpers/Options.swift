import ArgumentParser

/// The command-line options every text tool shares: an input file (or stdin)
/// and a `--json` flag for structured output.
public struct CommonOptions: ParsableArguments {
    @Argument(help: "Path to a text file. Omit to read from stdin.")
    public var file: String?

    @Flag(name: .long, help: "Output as JSON.")
    public var json = false

    public init() {}
}
