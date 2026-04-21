import Combine
import Foundation
import OpenFeature
import VWO_FME

public struct VWOFMEProviderMetadata: ProviderMetadata {
    public let name: String?

    public init(name: String? = "vwo-openfeature-provider-ios") {
        self.name = name
    }
}

public struct VWOFMEProviderOptions: Sendable {
    public let initializationTimeout: TimeInterval
    public let flagResolutionTimeout: TimeInterval
    public let useDeviceIdWhenTargetingKeyEmpty: Bool

    public init(
        initializationTimeout: TimeInterval = 30,
        flagResolutionTimeout: TimeInterval = 2,
        useDeviceIdWhenTargetingKeyEmpty: Bool = true
    ) {
        self.initializationTimeout = initializationTimeout
        self.flagResolutionTimeout = flagResolutionTimeout
        self.useDeviceIdWhenTargetingKeyEmpty = useDeviceIdWhenTargetingKeyEmpty
    }
}

public struct VWOFMEProviderConfig {
    public let sdkKey: String
    public let accountId: Int
    public let logLevel: LogLevelEnum
    public let logPrefix: String
    public let pollInterval: Int64?
    public let cachedSettingsExpiryTime: Int64?
    public let cachedDecisionExpiryTime: Int64?
    public let batchMinSize: Int?
    public let batchUploadTimeInterval: Int64?
    public let sdkName: String?
    public let sdkVersion: String?
    public let isUsageStatsDisabled: Bool
    public let isAliasingEnabled: Bool

    public init(
        sdkKey: String,
        accountId: Int,
        logLevel: LogLevelEnum = .error,
        logPrefix: String = "",
        pollInterval: Int64? = nil,
        cachedSettingsExpiryTime: Int64? = nil,
        cachedDecisionExpiryTime: Int64? = nil,
        batchMinSize: Int? = nil,
        batchUploadTimeInterval: Int64? = nil,
        sdkName: String? = nil,
        sdkVersion: String? = nil,
        isUsageStatsDisabled: Bool = false,
        isAliasingEnabled: Bool = false
    ) {
        self.sdkKey = sdkKey
        self.accountId = accountId
        self.logLevel = logLevel
        self.logPrefix = logPrefix
        self.pollInterval = pollInterval
        self.cachedSettingsExpiryTime = cachedSettingsExpiryTime
        self.cachedDecisionExpiryTime = cachedDecisionExpiryTime
        self.batchMinSize = batchMinSize
        self.batchUploadTimeInterval = batchUploadTimeInterval
        self.sdkName = sdkName
        self.sdkVersion = sdkVersion
        self.isUsageStatsDisabled = isUsageStatsDisabled
        self.isAliasingEnabled = isAliasingEnabled
    }
}

/// OpenFeature provider backed by the VWO FME iOS SDK.
///
/// Key mapping:
/// - Boolean flags: `key` is the VWO `featureKey` (or `featureKey.variableKey`; variable part is ignored).
/// - Typed flags (string/int/double/object): `key` must be `featureKey.variableKey`.
public final class VWOFMEProvider: FeatureProvider {
    public let hooks: [any Hook] = []
    public let metadata: ProviderMetadata = VWOFMEProviderMetadata()

    private let eventHandler = EventHandler()
    private let initOptions: VWOInitOptions?
    private let providerOptions: VWOFMEProviderOptions
    private let providedVWOInstance: VWOFme?

    private let accountId: Int?
    private let sdkKey: String?

    public init(
        config: VWOFMEProviderConfig,
        providerOptions: VWOFMEProviderOptions = VWOFMEProviderOptions()
    ) {
        self.initOptions = VWOInitOptions(
            sdkKey: config.sdkKey,
            accountId: config.accountId,
            logLevel: config.logLevel,
            logPrefix: config.logPrefix,
            cachedSettingsExpiryTime: config.cachedSettingsExpiryTime,
            cachedDecisionExpiryTime: config.cachedDecisionExpiryTime,
            pollInterval: config.pollInterval,
            batchMinSize: config.batchMinSize,
            batchUploadTimeInterval: config.batchUploadTimeInterval,
            sdkName: config.sdkName,
            sdkVersion: config.sdkVersion,
            isUsageStatsDisabled: config.isUsageStatsDisabled,
            isAliasingEnabled: config.isAliasingEnabled
        )
        self.providerOptions = providerOptions
        self.accountId = config.accountId
        self.sdkKey = config.sdkKey
        self.providedVWOInstance = nil
    }

    /// Use this initializer when caller already initialized VWO SDK and has a live instance.
    public init(
        vwo: VWOFme,
        providerOptions: VWOFMEProviderOptions = VWOFMEProviderOptions()
    ) {
        self.initOptions = nil
        self.providerOptions = providerOptions
        self.accountId = nil
        self.sdkKey = nil
        self.providedVWOInstance = vwo
    }

    // MARK: - EventPublisher

    public func observe() -> AnyPublisher<ProviderEvent?, Never> {
        eventHandler.observe()
    }

    // MARK: - Provider lifecycle

    public func initialize(initialContext: EvaluationContext?) async throws {
        if providedVWOInstance != nil {
            return
        }

        guard initOptions != nil else {
            let err = OpenFeatureError.providerNotReadyError
            eventHandler.send(.error())
            throw err
        }

        do {
            try await withThrowingTimeout(seconds: providerOptions.initializationTimeout) {
                try await self.initializeVWOSDK()
            }
        } catch {
            eventHandler.send(.error())
            throw error
        }
    }

    public func onContextSet(oldContext: EvaluationContext?, newContext: EvaluationContext) async throws {
        // VWO user context is per-evaluation (based on EvaluationContext), so nothing to persist.
    }

    // MARK: - Evaluations

    public func getBooleanEvaluation(
        key: String,
        defaultValue: Bool,
        context: EvaluationContext?
    ) throws -> ProviderEvaluation<Bool> {
        do {
            let (featureKey, _) = parseKey(key)
            let vwo = try getVWOInstanceOrThrow()
            let userContext = try makeVWOUserContext(from: context)
            let flag = try resolveFlagSynchronously(vwo: vwo, featureKey: featureKey, userContext: userContext)
            return ProviderEvaluation(value: flag.isEnabled())
        } catch {
            return ProviderEvaluation(value: defaultValue, errorCode: .general, errorMessage: "\(error)")
        }
    }

    public func getStringEvaluation(
        key: String,
        defaultValue: String,
        context: EvaluationContext?
    ) throws -> ProviderEvaluation<String> {
        do {
            let (featureKey, explicitVariableKey) = parseKey(key)
            let variableKey = resolveVariableKey(explicitVariableKey: explicitVariableKey, context: context)
            guard let variableKey else {
                return ProviderEvaluation(
                    value: defaultValue,
                    errorCode: .parseError,
                    errorMessage: "Variable key missing. Use 'featureKey.variableKey' or set context attribute 'key'."
                )
            }

            let vwo = try getVWOInstanceOrThrow()
            let userContext = try makeVWOUserContext(from: context)
            let flag = try resolveFlagSynchronously(vwo: vwo, featureKey: featureKey, userContext: userContext)

            let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultValue)
            guard let typed = anyVal as? String else { throw OpenFeatureError.typeMismatchError }
            return ProviderEvaluation(value: typed)
        } catch {
            return ProviderEvaluation(value: defaultValue, errorCode: .general, errorMessage: "\(error)")
        }
    }

    public func getIntegerEvaluation(
        key: String,
        defaultValue: Int64,
        context: EvaluationContext?
    ) throws -> ProviderEvaluation<Int64> {
        do {
            let (featureKey, explicitVariableKey) = parseKey(key)
            let variableKey = resolveVariableKey(explicitVariableKey: explicitVariableKey, context: context)
            guard let variableKey else {
                return ProviderEvaluation(
                    value: defaultValue,
                    errorCode: .parseError,
                    errorMessage: "Variable key missing. Use 'featureKey.variableKey' or set context attribute 'key'."
                )
            }

            let vwo = try getVWOInstanceOrThrow()
            let userContext = try makeVWOUserContext(from: context)
            let flag = try resolveFlagSynchronously(vwo: vwo, featureKey: featureKey, userContext: userContext)

            let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultValue)
            if let int64 = anyVal as? Int64 { return ProviderEvaluation(value: int64) }
            if let int = anyVal as? Int { return ProviderEvaluation(value: Int64(int)) }
            if let double = anyVal as? Double { return ProviderEvaluation(value: Int64(double)) }
            throw OpenFeatureError.typeMismatchError
        } catch {
            return ProviderEvaluation(value: defaultValue, errorCode: .general, errorMessage: "\(error)")
        }
    }

    public func getDoubleEvaluation(
        key: String,
        defaultValue: Double,
        context: EvaluationContext?
    ) throws -> ProviderEvaluation<Double> {
        do {
            let (featureKey, explicitVariableKey) = parseKey(key)
            let variableKey = resolveVariableKey(explicitVariableKey: explicitVariableKey, context: context)
            guard let variableKey else {
                return ProviderEvaluation(
                    value: defaultValue,
                    errorCode: .parseError,
                    errorMessage: "Variable key missing. Use 'featureKey.variableKey' or set context attribute 'key'."
                )
            }

            let vwo = try getVWOInstanceOrThrow()
            let userContext = try makeVWOUserContext(from: context)
            let flag = try resolveFlagSynchronously(vwo: vwo, featureKey: featureKey, userContext: userContext)

            let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultValue)
            if let dbl = anyVal as? Double { return ProviderEvaluation(value: dbl) }
            if let int64 = anyVal as? Int64 { return ProviderEvaluation(value: Double(int64)) }
            if let int = anyVal as? Int { return ProviderEvaluation(value: Double(int)) }
            throw OpenFeatureError.typeMismatchError
        } catch {
            return ProviderEvaluation(value: defaultValue, errorCode: .general, errorMessage: "\(error)")
        }
    }

    public func getObjectEvaluation(
        key: String,
        defaultValue: Value,
        context: EvaluationContext?
    ) throws -> ProviderEvaluation<Value> {
        do {
            let (featureKey, explicitVariableKey) = parseKey(key)
            let variableKey = resolveVariableKey(explicitVariableKey: explicitVariableKey, context: context)
            guard let variableKey else {
                return ProviderEvaluation(
                    value: defaultValue,
                    errorCode: .parseError,
                    errorMessage: "Variable key missing. Use 'featureKey.variableKey' or set context attribute 'key'."
                )
            }

            let vwo = try getVWOInstanceOrThrow()
            let userContext = try makeVWOUserContext(from: context)
            let flag = try resolveFlagSynchronously(vwo: vwo, featureKey: featureKey, userContext: userContext)

            let defaultAny = openFeatureValueToAny(defaultValue) ?? NSNull()
            let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultAny)
            let value = anyToOpenFeatureValue(anyVal) ?? defaultValue
            return ProviderEvaluation(value: value)
        } catch {
            return ProviderEvaluation(value: defaultValue, errorCode: .general, errorMessage: "\(error)")
        }
    }

}

// MARK: - Internal helpers

private extension VWOFMEProvider {
    func initializeVWOSDK() async throws {
        guard let initOptions else {
            throw OpenFeatureError.providerNotReadyError
        }
        try await withCheckedThrowingContinuation { continuation in
            VWOFme.initialize(options: initOptions) { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let err):
                    continuation.resume(throwing: OpenFeatureError.providerFatalError(message: "\(err)"))
                }
            }
        }
    }

    func getVWOInstanceOrThrow() throws -> VWOFme {
        if let providedVWOInstance {
            return providedVWOInstance
        }
        // SDK supports multi-instance; prefer account-specific instance when available.
        if let instance = VWOFme.getInstance(accountId: accountId, sdkKey: sdkKey) {
            return instance
        }
        throw OpenFeatureError.providerNotReadyError
    }

    func resolveVariableKey(explicitVariableKey: String?, context: EvaluationContext?) -> String? {
        if let explicitVariableKey, !explicitVariableKey.isEmpty {
            return explicitVariableKey
        }
        let contextKey = context?.getValue(key: "key")?.asString()?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let contextKey, !contextKey.isEmpty {
            return contextKey
        }
        return nil
    }

    func parseKey(_ key: String) -> (featureKey: String, variableKey: String?) {
        // Only split on the first '.', so variable keys may contain dots after.
        guard let dot = key.firstIndex(of: ".") else { return (key, nil) }
        let featureKey = String(key[..<dot])
        let variableKey = String(key[key.index(after: dot)...])
        return (featureKey, variableKey.isEmpty ? nil : variableKey)
    }

    func makeVWOUserContext(from context: EvaluationContext?) throws -> VWOUserContext {
        let ctx = context ?? VWOEmptyEvaluationContext()

        let targetingKey = ctx.getTargetingKey().trimmingCharacters(in: .whitespacesAndNewlines)
        let attributes = ctx.asMap()

        let attrUserId = attributes["id"]?.asString()?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let userId = !targetingKey.isEmpty ? targetingKey : attrUserId

        let shouldUseDeviceIdFromContext = attributes["shouldUseDeviceIdAsUserId"]?.asBoolean()
        let shouldUseDeviceId = shouldUseDeviceIdFromContext ?? (providerOptions.useDeviceIdWhenTargetingKeyEmpty && userId.isEmpty)

        let postSegmentationVariables: [String]? = attributes["postSegmentationVariables"]?
            .asList()?
            .compactMap { $0.asString() }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let customVariables: [String: Any] = {
            if let explicitCustomVars = attributes["customVariables"]?.asStructure() {
                return explicitCustomVars.reduce(into: [:]) { partial, kv in
                    if let any = openFeatureValueToAny(kv.value) {
                        partial[kv.key] = any
                    }
                }
            }

            let reservedKeys: Set<String> = [
                "id",
                "key",
                "shouldUseDeviceIdAsUserId",
                "customVariables",
                "postSegmentationVariables",
                "variationTargetingVariables"
            ]

            return attributes.reduce(into: [:]) { partial, kv in
                guard !reservedKeys.contains(kv.key) else { return }
                if let any = openFeatureValueToAny(kv.value) {
                    partial[kv.key] = any
                }
            }
        }()

        if !userId.isEmpty {
            return VWOUserContext(
                id: userId,
                shouldUseDeviceIdAsUserId: shouldUseDeviceId,
                customVariables: customVariables,
                postSegmentationVariables: postSegmentationVariables
            )
        }

        if shouldUseDeviceId {
            return VWOUserContext(
                id: nil,
                shouldUseDeviceIdAsUserId: true,
                customVariables: customVariables,
                postSegmentationVariables: postSegmentationVariables
            )
        }

        throw OpenFeatureError.targetingKeyMissingError
    }

    func resolveFlagSynchronously(vwo: VWOFme, featureKey: String, userContext: VWOUserContext) throws -> GetFlag {
        let semaphore = DispatchSemaphore(value: 0)
        var resultFlag: GetFlag?

        vwo.getFlag(featureKey: featureKey, context: userContext) { flag in
            resultFlag = flag
            semaphore.signal()
        }

        let deadline = DispatchTime.now() + providerOptions.flagResolutionTimeout
        if semaphore.wait(timeout: deadline) == .timedOut {
            throw OpenFeatureError.generalError(message: "Timed out resolving flag '\(featureKey)'")
        }
        guard let flag = resultFlag else {
            throw OpenFeatureError.generalError(message: "Failed to resolve flag '\(featureKey)'")
        }
        return flag
    }
}

private final class VWOEmptyEvaluationContext: EvaluationContext {
    private var targetingKey: String = ""

    func getTargetingKey() -> String { targetingKey }
    func setTargetingKey(targetingKey: String) { self.targetingKey = targetingKey }
    func deepCopy() -> EvaluationContext { self }
    func keySet() -> Set<String> { [] }
    func getValue(key: String) -> Value? { nil }
    func asMap() -> [String: Value] { [:] }
    func asObjectMap() -> [String: AnyHashable?] { [:] }
}

private func openFeatureValueToAny(_ value: Value) -> Any? {
    switch value {
    case .boolean(let b): return b
    case .string(let s): return s
    case .integer(let i): return i
    case .double(let d): return d
    case .date(let dt): return dt
    case .list(let list): return list.compactMap(openFeatureValueToAny)
    case .structure(let dict):
        return dict.compactMapValues(openFeatureValueToAny)
    case .null:
        return nil
    }
}

private func anyToOpenFeatureValue(_ any: Any) -> Value? {
    if let v = any as? Value { return v }
    if let b = any as? Bool { return .boolean(b) }
    if let s = any as? String { return .string(s) }
    if let i = any as? Int64 { return .integer(i) }
    if let i = any as? Int { return .integer(Int64(i)) }
    if let d = any as? Double { return .double(d) }
    if let f = any as? Float { return .double(Double(f)) }
    if let dt = any as? Date { return .date(dt) }

    if let arr = any as? [Any] {
        return .list(arr.compactMap(anyToOpenFeatureValue))
    }
    if let dict = any as? [String: Any] {
        var out: [String: Value] = [:]
        for (k, v) in dict {
            if let vv = anyToOpenFeatureValue(v) {
                out[k] = vv
            }
        }
        return .structure(out)
    }

    return nil
}

private func withThrowingTimeout<T>(
    seconds: TimeInterval,
    operation: @escaping @Sendable () async throws -> T
) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await operation() }
        group.addTask {
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            throw OpenFeatureError.providerNotReadyError
        }
        let result = try await group.next()!
        group.cancelAll()
        return result
    }
}

