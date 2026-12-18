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

    /// Whether the foundation model is available on this machine.
    ///
    /// On macOS versions before 26 (or any platform without the framework),
    /// this returns `false` and calling `generate` throws `ModelError.unavailable`.
    public static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26, *) {
            return SystemLanguageModel.default.isAvailable
        }
        return false
        #else
        return false
        #endif
    }

    #if canImport(FoundationModels)

    /// Check that the Foundation Models framework is available at runtime.
    @available(macOS 26, *)
    public static func ensureAvailable() throws {
        guard SystemLanguageModel.default.isAvailable else {
            throw ModelError.unavailable
        }
    }

    /// Send a prompt and return the response text.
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

    /// Send a prompt and decode the reply into a typed value.
    ///
    /// Uses Foundation Models' structured-output support, so the caller gets a
    /// real value back instead of a string it has to parse by hand.
    @available(macOS 26, *)
    public static func generate<Payload: Generable>(
        instructions: String? = nil,
        prompt: String,
        as type: Payload.Type
    ) async throws -> Payload {
        try ensureAvailable()

        let session: LanguageModelSession
        if let instructions {
            session = LanguageModelSession(instructions: instructions)
        } else {
            session = LanguageModelSession()
        }

        let response = try await session.respond(to: prompt, generating: type)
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

    @available(macOS 26, *)
    public static func generate<Payload>(
        instructions: String? = nil,
        prompt: String,
        as type: Payload.Type
    ) async throws -> Payload {
        throw ModelError.unavailable
    }

    #endif
}
