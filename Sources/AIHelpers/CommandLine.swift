import ArgumentParser
import Foundation

/// The command-line front end shared by every tool in this package.
///
/// ArgumentParser renders a different amount of text depending on which option
/// was wrong: a missing required option dumps the entire help screen, an
/// unknown option prints only the usage line, and an invalid value adds a
/// single "Help:" line for that option. Three shapes for one family of
/// mistakes is not something a user should have to guess at.
///
/// `CLI.main` gives every tool the same output: an `error:` line, the usage
/// for the command that failed, and a pointer to the full help. The exit
/// status is 64 -- "you didn't use this command right" -- so a script can
/// tell a mistaken invocation from a failure during the work.
public enum CLI {

    /// Status code meaning "you didn't use this command right".
    private static let usageError: Int32 = 64

    /// Run a synchronous tool, reporting any failure in the shared format.
    public static func main<T: ParsableCommand>(_ type: T.Type) {
        do {
            var command = try type.parseAsRoot()
            try command.run()
        } catch {
            report(error, for: type)
        }
    }

    /// Run an asynchronous tool, reporting any failure in the shared format.
    public static func main<T: AsyncParsableCommand>(_ type: T.Type) async {
        do {
            var command = try type.parseAsRoot()
            if var asyncCommand = command as? AsyncParsableCommand {
                try await asyncCommand.run()
            } else {
                try command.run()
            }
        } catch {
            report(error, for: type)
        }
    }

    // MARK: - Private

    /// The uniform failure text: an "Error: " line, the usage for the
    /// command that failed, and a pointer to the full help.
    ///
    /// ArgumentParser renders a different amount of text depending on which
    /// option was wrong, so every failure is reshaped into this one shape
    /// before it reaches the user.
    static func errorText<T: ParsableCommand>(_ error: any Error, for type: T.Type) -> String {
        var output = "Error: \(type.message(for: error))"

        let usage = type.usageString()
        if !usage.isEmpty {
            output += "\n\n\(usage)"
        }

        output += "\n\nSee '--help' for more information."
        return output
    }

    /// Print the error and the usage for the command, then exit.
    ///
    /// A help request (or any other clean exit) is not a failure: it is handed
    /// back to ArgumentParser so the requested text is shown and the process
    /// exits 0, exactly as if the flag had never been intercepted.
    private static func report<T: ParsableCommand>(_ error: any Error, for type: T.Type) -> Never {
        guard !type.exitCode(for: error).isSuccess else {
            // Not a failure the user can act on -- a help/version request.
            type.exit(withError: error)
        }

        let errorStream = FileHandle.standardError
        if let data = errorText(error, for: type).data(using: .utf8) {
            try? errorStream.write(contentsOf: data)
        }

        exit(usageError)
    }
}
