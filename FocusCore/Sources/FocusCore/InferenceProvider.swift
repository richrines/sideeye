import Foundation

public enum InferenceProvider: String, CaseIterable, Sendable {
    case openRouter = "OpenRouter"
    case nito = "Nito"

    public static let nitoModel = "google/gemma-4-31b-it:confidential"

    var chatEndpoint: URL {
        switch self {
        case .openRouter: Describer.endpoint
        case .nito: URL(string: "https://app.trynito.ai/v1/chat/completions")!
        }
    }

    /// Recognize keys from the other provider before a copy/paste mistake sends one to the wrong host.
    public func acceptsKey(_ key: String) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        switch self {
        case .openRouter: return !trimmed.hasPrefix("nito_") && !trimmed.hasPrefix("z_sk_")
        case .nito: return !trimmed.hasPrefix("sk-or-")
        }
    }

    public var keysURL: URL {
        switch self {
        case .openRouter: URL(string: "https://openrouter.ai/settings/keys")!
        case .nito: URL(string: "https://app.trynito.ai/api")!
        }
    }

    public var billingURL: URL {
        switch self {
        case .openRouter: Credit.addCreditPage
        case .nito: URL(string: "https://app.trynito.ai/billing")!
        }
    }
}
