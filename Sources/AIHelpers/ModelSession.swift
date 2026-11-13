import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

public enum ModelError: Error, CustomStringConvertible {
    case unavailable

    public var description: String {
        switch self {
        case .unavailable:
            return """
            Apple Intelligence is not available. \
            Requires: macOS 26+ with Apple Silicon and Apple Intelligence enabled in System Settings.
            """
        }
    }
}

/// Convenience wrapper around FoundationModels for CLI use.
///
/// The on-device foundation model requires macOS 26+. On earlier macOS versions
/// the tools that depend on this will print a clear error message.
public enum ModelSession {

    #if canImport(FoundationModels)

    /// Check that the Foundation Models framework is available at runtime.
    @available(macOS 26, *)
    public static func ensureAvailable() throws {
        guard SystemLanguageModel.default.isAvailable else {
            throw ModelError.unavailable
        }
    }

    /// Send a prompt (with optional system instructions) and return the response text.
    @available(macOS 26, *)
    public static func generate(
        instructions: String? = nil,
        prompt: String
    ) async throws -> String {
        try ensureAvailable()

        let session: LanguageModelSession
        if let instructions {
            session = LanguageModelSession(instructions: instructions)
        } else {
            session = LanguageModelSession()
        }

        let response = try await session.respond(to: prompt)
        return response.content
    }

    #else

    // Stub for platforms where FoundationModels doesn't exist at all (e.g. Linux).
    @available(macOS 26, *)
    public static func ensureAvailable() throws {
        throw ModelError.unavailable
    }

    @available(macOS 26, *)
    public static func generate(
        instructions: String? = nil,
        prompt: String
    ) async throws -> String {
        throw ModelError.unavailable
    }

    #endif
}
