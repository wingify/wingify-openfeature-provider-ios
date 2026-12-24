/**
 * Copyright 2026 Wingify Software Pvt. Ltd.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 * http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import Combine
import Foundation
import OpenFeature
import Wingify_FME

/// Metadata that identifies this provider to OpenFeature.
public struct WingifyFMEProviderMetadata: ProviderMetadata {
    /// The provider name reported by OpenFeature.
    public let name: String?

    /// Creates provider metadata.
    ///
    /// - Parameter name: The name OpenFeature reports for this provider. The default is `wingify-openfeature-provider-ios`.
    public init(name: String? = "wingify-openfeature-provider-ios") {
        self.name = name
    }
}

/// Flag timeout and user-identity fallback used while the provider talks to Wingify FME.
public struct WingifyFMEProviderOptions: Sendable {
    /// The maximum time, in seconds, to wait for a single flag evaluation.
    public let flagResolutionTimeout: TimeInterval

    /// A Boolean value that indicates whether the device identifier is used when the evaluation context has no user id.
    public let useDeviceIdWhenTargetingKeyEmpty: Bool

    /// Creates provider runtime options.
    ///
    /// - Parameters:
    ///   - flagResolutionTimeout: The maximum time, in seconds, to wait for a single flag evaluation. The default is 2.
    ///   - useDeviceIdWhenTargetingKeyEmpty: Pass `true` to use the device identifier when the targeting key and context `id` are empty. The default is `true`.
    public init(
        flagResolutionTimeout: TimeInterval = 2,
        useDeviceIdWhenTargetingKeyEmpty: Bool = true
    ) {
        self.flagResolutionTimeout = flagResolutionTimeout
        self.useDeviceIdWhenTargetingKeyEmpty = useDeviceIdWhenTargetingKeyEmpty
    }
}

/// Credentials and SDK settings used to initialize Wingify FME.
public struct WingifyFMEProviderConfig {
    /// The SDK key from the Wingify FME account.
    public let sdkKey: String

    /// The Wingify FME account identifier.
    public let accountId: Int

    /// The minimum severity written to the SDK log.
    public let logLevel: LogLevelEnum

    /// The prefix prepended to SDK log messages.
    public let logPrefix: String

    /// The interval, in milliseconds, between settings polls. Pass `nil` to use the SDK default.
    public let pollInterval: Int64?

    /// The time, in milliseconds, before cached settings expire. Pass `nil` to use the SDK default.
    public let cachedSettingsExpiryTime: Int64?

    /// The time, in milliseconds, before a cached decision expires. Pass `nil` to use the SDK default.
    public let cachedDecisionExpiryTime: Int64?

    /// The minimum number of events in a batch before upload. Pass `nil` to use the SDK default.
    public let batchMinSize: Int?

    /// The interval, in milliseconds, between batch uploads. Pass `nil` to use the SDK default.
    public let batchUploadTimeInterval: Int64?

    /// The name reported for the integrating SDK. Pass `nil` to use the SDK default.
    public let sdkName: String?

    /// The version reported for the integrating SDK. Pass `nil` to use the SDK default.
    public let sdkVersion: String?

    /// A Boolean value that indicates whether usage statistics collection is disabled.
    public let isUsageStatsDisabled: Bool

    /// A Boolean value that indicates whether user aliasing is enabled.
    public let isAliasingEnabled: Bool

    /// Creates the configuration used to start Wingify FME.
    ///
    /// - Parameters:
    ///   - sdkKey: The SDK key from the Wingify FME account.
    ///   - accountId: The Wingify FME account identifier.
    ///   - logLevel: The minimum severity written to the SDK log. The default is ``LogLevelEnum/error``.
    ///   - logPrefix: The prefix prepended to SDK log messages. The default is an empty string.
    ///   - pollInterval: The interval, in milliseconds, between settings polls. The default is `nil`.
    ///   - cachedSettingsExpiryTime: The time, in milliseconds, before cached settings expire. The default is `nil`.
    ///   - cachedDecisionExpiryTime: The time, in milliseconds, before a cached decision expires. The default is `nil`.
    ///   - batchMinSize: The minimum number of events in a batch before upload. The default is `nil`.
    ///   - batchUploadTimeInterval: The interval, in milliseconds, between batch uploads. The default is `nil`.
    ///   - sdkName: The name reported for the integrating SDK. The default is `nil`.
    ///   - sdkVersion: The version reported for the integrating SDK. The default is `nil`.
    ///   - isUsageStatsDisabled: Pass `true` to disable usage statistics. The default is `false`.
    ///   - isAliasingEnabled: Pass `true` to allow user aliasing. The default is `false`.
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

/// An OpenFeature provider that evaluates flags with the Wingify FME iOS SDK.
///
/// Boolean evaluations use `key` as the Wingify feature key. A `featureKey.variableKey`
/// form is accepted, and the variable portion is ignored.
/// String, integer, and double evaluations require `featureKey.variableKey`,
/// or a context attribute named `key` that supplies the variable key.
/// Object evaluation uses that same variable key to read one JSON variable.
/// When the variable key is omitted, object evaluation returns every variable on the flag.
/// ``Client/getObjectValue()`` reads the feature name from the context attribute `featureKey` and returns that list.
///
/// Flag evaluation blocks the calling thread until Wingify FME returns, or until
/// ``WingifyFMEProviderOptions/flagResolutionTimeout`` elapses. Call the OpenFeature
/// getters from a background thread.
///
/// OpenFeature Swift 0.3 has no tracking API. Call ``trackEvent(eventName:context:eventProperties:)``
/// to send a Wingify conversion event, and ``setAttribute(attributes:context:)`` to store user attributes.
public final class WingifyFMEProvider: FeatureProvider {
    /// Hooks invoked around flag evaluation. This provider registers none.
    public let hooks: [any Hook] = []

    /// Metadata that identifies this provider to OpenFeature.
    public let metadata: ProviderMetadata = WingifyFMEProviderMetadata()

    private let eventHandler = EventHandler()
    private let initOptions: WingifyInitOptions?
    private let providerOptions: WingifyFMEProviderOptions
    private let providedWingifyInstance: WingifyFme?

    private let accountId: Int?
    private let sdkKey: String?

    /// Creates a provider that initializes Wingify FME from the given configuration.
    ///
    /// Call ``initialize(initialContext:)`` before evaluating flags. The provider starts
    /// the SDK during that call.
    ///
    /// - Parameters:
    ///   - config: The SDK credentials and runtime settings.
    ///   - providerOptions: The flag timeout and the device-id fallback. The default uses a 2-second flag timeout.
    public init(
        config: WingifyFMEProviderConfig,
        providerOptions: WingifyFMEProviderOptions = WingifyFMEProviderOptions()
    ) {
        self.initOptions = WingifyInitOptions(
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
        self.providedWingifyInstance = nil
    }

    /// Creates a provider that uses a Wingify FME instance you already initialized.
    ///
    /// ``initialize(initialContext:)`` returns immediately and does not start the SDK again.
    ///
    /// - Parameters:
    ///   - wingify: A live ``WingifyFme`` instance.
    ///   - providerOptions: The flag timeout and the device-id fallback. The default uses a 2-second flag timeout.
    public init(
        wingify: WingifyFme,
        providerOptions: WingifyFMEProviderOptions = WingifyFMEProviderOptions()
    ) {
        self.initOptions = nil
        self.providerOptions = providerOptions
        self.accountId = nil
        self.sdkKey = nil
        self.providedWingifyInstance = wingify
    }

    // MARK: - EventPublisher

    /// Returns a publisher that emits provider lifecycle events.
    ///
    /// The publisher emits an error event when initialization fails. It does not emit a value on success.
    ///
    /// - Returns: A publisher of optional provider events that never fails.
    public func observe() -> AnyPublisher<ProviderEvent?, Never> {
        eventHandler.observe()
    }

    // MARK: - Provider lifecycle

    /// Initializes the Wingify FME SDK when this provider owns startup.
    ///
    /// If you created the provider with an existing ``WingifyFme`` instance, this method returns without doing additional work.
    /// This method returns when the SDK initialization callback finishes.
    ///
    /// - Parameter initialContext: The evaluation context supplied by OpenFeature. This provider applies context on each evaluation and does not store this value.
    /// - Throws: ``OpenFeatureError/providerNotReadyError`` when configuration is missing.
    ///   Throws ``OpenFeatureError/providerFatalError(message:)`` when the SDK reports an initialization failure.
    public func initialize(initialContext: EvaluationContext?) async throws {
        if providedWingifyInstance != nil {
            return
        }

        guard initOptions != nil else {
            let err = OpenFeatureError.providerNotReadyError
            eventHandler.send(.error())
            throw err
        }

        do {
            try await initializeWingifySDK()
        } catch {
            eventHandler.send(.error())
            throw error
        }
    }

    /// Handles a change to the OpenFeature evaluation context.
    ///
    /// Wingify user context is built from the evaluation context on each flag read, so this method does not store the new context.
    ///
    /// - Parameters:
    ///   - oldContext: The context that was active before the change.
    ///   - newContext: The context OpenFeature will use for later evaluations.
    /// - Throws: This implementation does not throw.
    public func onContextSet(oldContext: EvaluationContext?, newContext: EvaluationContext) async throws {
    }

    // MARK: - Evaluations

    /// Evaluates a Boolean feature flag.
    ///
    /// `key` is the Wingify feature key. If `key` contains a dot, only the text before the first dot is used.
    /// A failure returns `defaultValue`. An ``OpenFeatureError`` keeps its error code. Any other error uses ``ErrorCode/general``.
    ///
    /// - Parameters:
    ///   - key: The feature key to evaluate.
    ///   - defaultValue: The value to return when evaluation fails.
    ///   - context: The evaluation context that supplies the user id and attributes. Pass `nil` to use an empty context.
    /// - Returns: The flag's enabled state, or `defaultValue` when evaluation fails.
    /// - Throws: This implementation catches evaluation errors and returns them in the evaluation instead of throwing.
    public func getBooleanEvaluation(
        key: String,
        defaultValue: Bool,
        context: EvaluationContext?
    ) throws -> ProviderEvaluation<Bool> {
        do {
            let (featureKey, _) = parseKey(key)
            let wingify = try getWingifyInstanceOrThrow()
            let userContext = try makeWingifyUserContext(from: context)
            let flag = try resolveFlagSynchronously(wingify: wingify, featureKey: featureKey, userContext: userContext)
            return ProviderEvaluation(value: flag.isEnabled())
        } catch {
            return failedEvaluation(defaultValue: defaultValue, error: error)
        }
    }

    /// Evaluates a string variable on a feature flag.
    ///
    /// Pass `key` as `featureKey.variableKey`, or set a context attribute named `key` to the variable key.
    /// A missing variable key returns `defaultValue` with ``ErrorCode/parseError``.
    /// An ``OpenFeatureError`` keeps its error code. Any other error uses ``ErrorCode/general``.
    ///
    /// - Parameters:
    ///   - key: The feature key and variable key, separated by the first dot.
    ///   - defaultValue: The value to return when the variable is missing or evaluation fails.
    ///   - context: The evaluation context that supplies the user id, attributes, and an optional variable key. Pass `nil` to use an empty context.
    /// - Returns: The string variable, or `defaultValue` when evaluation fails.
    /// - Throws: This implementation catches evaluation errors and returns them in the evaluation instead of throwing.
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

            let wingify = try getWingifyInstanceOrThrow()
            let userContext = try makeWingifyUserContext(from: context)
            let flag = try resolveFlagSynchronously(wingify: wingify, featureKey: featureKey, userContext: userContext)

            let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultValue)
            guard let typed = anyVal as? String else { throw OpenFeatureError.typeMismatchError }
            return ProviderEvaluation(value: typed)
        } catch {
            return failedEvaluation(defaultValue: defaultValue, error: error)
        }
    }

    /// Evaluates an integer variable on a feature flag.
    ///
    /// Pass `key` as `featureKey.variableKey`, or set a context attribute named `key` to the variable key.
    /// Numeric values are converted to `Int64` when the SDK returns `Int` or `Double`.
    /// A missing variable key returns `defaultValue` with ``ErrorCode/parseError``.
    /// An ``OpenFeatureError`` keeps its error code. Any other error uses ``ErrorCode/general``.
    ///
    /// - Parameters:
    ///   - key: The feature key and variable key, separated by the first dot.
    ///   - defaultValue: The value to return when the variable is missing or evaluation fails.
    ///   - context: The evaluation context that supplies the user id, attributes, and an optional variable key. Pass `nil` to use an empty context.
    /// - Returns: The integer variable, or `defaultValue` when evaluation fails.
    /// - Throws: This implementation catches evaluation errors and returns them in the evaluation instead of throwing.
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

            let wingify = try getWingifyInstanceOrThrow()
            let userContext = try makeWingifyUserContext(from: context)
            let flag = try resolveFlagSynchronously(wingify: wingify, featureKey: featureKey, userContext: userContext)

            let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultValue)
            if let int64 = anyVal as? Int64 { return ProviderEvaluation(value: int64) }
            if let int = anyVal as? Int { return ProviderEvaluation(value: Int64(int)) }
            if let double = anyVal as? Double { return ProviderEvaluation(value: Int64(double)) }
            throw OpenFeatureError.typeMismatchError
        } catch {
            return failedEvaluation(defaultValue: defaultValue, error: error)
        }
    }

    /// Evaluates a floating-point variable on a feature flag.
    ///
    /// Pass `key` as `featureKey.variableKey`, or set a context attribute named `key` to the variable key.
    /// Integer values returned by the SDK are converted to `Double`.
    /// A missing variable key returns `defaultValue` with ``ErrorCode/parseError``.
    /// An ``OpenFeatureError`` keeps its error code. Any other error uses ``ErrorCode/general``.
    ///
    /// - Parameters:
    ///   - key: The feature key and variable key, separated by the first dot.
    ///   - defaultValue: The value to return when the variable is missing or evaluation fails.
    ///   - context: The evaluation context that supplies the user id, attributes, and an optional variable key. Pass `nil` to use an empty context.
    /// - Returns: The floating-point variable, or `defaultValue` when evaluation fails.
    /// - Throws: This implementation catches evaluation errors and returns them in the evaluation instead of throwing.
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

            let wingify = try getWingifyInstanceOrThrow()
            let userContext = try makeWingifyUserContext(from: context)
            let flag = try resolveFlagSynchronously(wingify: wingify, featureKey: featureKey, userContext: userContext)

            let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultValue)
            if let dbl = anyVal as? Double { return ProviderEvaluation(value: dbl) }
            if let int64 = anyVal as? Int64 { return ProviderEvaluation(value: Double(int64)) }
            if let int = anyVal as? Int { return ProviderEvaluation(value: Double(int)) }
            throw OpenFeatureError.typeMismatchError
        } catch {
            return failedEvaluation(defaultValue: defaultValue, error: error)
        }
    }

    /// Evaluates a structured variable on a feature flag.
    ///
    /// Pass `key` as `featureKey.variableKey`, or set a context attribute named `key` to the variable key, to read that one JSON variable.
    /// When neither source supplies a variable key, this returns every variable on the flag as a list.
    /// Each list item has `key`, `value`, `type`, and `id`.
    /// Lists and dictionaries from the SDK are converted to OpenFeature ``Value`` values.
    /// A value that cannot be converted returns `defaultValue` with ``ErrorCode/typeMismatch``.
    /// An ``OpenFeatureError`` keeps its error code. Any other error uses ``ErrorCode/general``.
    ///
    /// - Parameters:
    ///   - key: The feature key, or the feature key and variable key separated by the first dot.
    ///   - defaultValue: The value to return when evaluation fails.
    ///   - context: The evaluation context that supplies the user id, attributes, and an optional variable key. Pass `nil` to use an empty context.
    /// - Returns: The JSON variable, every variable on the flag when no variable key is given, or `defaultValue` when evaluation fails.
    /// - Throws: This implementation catches evaluation errors and returns them in the evaluation instead of throwing.
    public func getObjectEvaluation(
        key: String,
        defaultValue: Value,
        context: EvaluationContext?
    ) throws -> ProviderEvaluation<Value> {
        do {
            let (featureKey, explicitVariableKey) = parseKey(key)
            let variableKey = resolveVariableKey(explicitVariableKey: explicitVariableKey, context: context)

            let wingify = try getWingifyInstanceOrThrow()
            let userContext = try makeWingifyUserContext(from: context)
            let flag = try resolveFlagSynchronously(wingify: wingify, featureKey: featureKey, userContext: userContext)

            if let variableKey {
                let defaultAny = openFeatureValueToAny(defaultValue) ?? NSNull()
                let anyVal = flag.getVariable(key: variableKey, defaultValue: defaultAny)
                guard let value = anyToOpenFeatureValue(anyVal) else {
                    throw OpenFeatureError.typeMismatchError
                }
                return ProviderEvaluation(value: value)
            }

            guard let value = openFeatureValue(fromVariables: flag.getVariables()) else {
                throw OpenFeatureError.typeMismatchError
            }
            return ProviderEvaluation(value: value)
        } catch {
            return failedEvaluation(defaultValue: defaultValue, error: error)
        }
    }

    // MARK: - Wingify FME APIs

    /// Tracks a conversion event with Wingify FME.
    ///
    /// OpenFeature Swift 0.3 has no `client.track`. This method maps to `WingifyFme.trackEvent`.
    /// When `context` is `nil`, the current OpenFeature evaluation context is used.
    /// OpenFeature ``Value`` entries in `eventProperties` are converted before they are sent.
    ///
    /// - Parameters:
    ///   - eventName: The event name configured in Wingify FME.
    ///   - context: The evaluation context that supplies the user id and attributes. Pass `nil` to use the current OpenFeature evaluation context.
    ///   - eventProperties: Optional properties sent with the event. The default is `nil`.
    /// - Throws: ``OpenFeatureError/providerNotReadyError`` when the SDK is not initialized.
    ///   Throws ``OpenFeatureError/targetingKeyMissingError`` when no user id is available and device-id fallback is disabled.
    public func trackEvent(
        eventName: String,
        context: EvaluationContext? = nil,
        eventProperties: [String: Any]? = nil
    ) throws {
        let wingify = try getWingifyInstanceOrThrow()
        let userContext = try makeWingifyUserContext(from: resolvedEvaluationContext(context))
        wingify.trackEvent(
            eventName: eventName,
            context: userContext,
            eventProperties: sdkProperties(from: eventProperties)
        )
    }

    /// Stores user attributes in Wingify FME.
    ///
    /// This method maps to `WingifyFme.setAttribute`.
    /// When `context` is `nil`, the current OpenFeature evaluation context is used.
    /// OpenFeature ``Value`` entries in `attributes` are converted before they are sent.
    ///
    /// - Parameters:
    ///   - attributes: The attribute names and values to store for the user.
    ///   - context: The evaluation context that supplies the user id and attributes. Pass `nil` to use the current OpenFeature evaluation context.
    /// - Throws: ``OpenFeatureError/providerNotReadyError`` when the SDK is not initialized.
    ///   Throws ``OpenFeatureError/targetingKeyMissingError`` when no user id is available and device-id fallback is disabled.
    public func setAttribute(
        attributes: [String: Any],
        context: EvaluationContext? = nil
    ) throws {
        let wingify = try getWingifyInstanceOrThrow()
        let userContext = try makeWingifyUserContext(from: resolvedEvaluationContext(context))
        wingify.setAttribute(attributes: sdkProperties(from: attributes), context: userContext)
    }

}

// MARK: - Internal helpers

extension WingifyFMEProvider {
    /// Returns a default evaluation that preserves an OpenFeature error code.
    ///
    /// - Parameters:
    ///   - defaultValue: The value to return.
    ///   - error: The error that caused evaluation to fail.
    /// - Returns: An evaluation whose error code comes from `error` when it is an ``OpenFeatureError``, and ``ErrorCode/general`` otherwise.
    func failedEvaluation<T>(defaultValue: T, error: Error) -> ProviderEvaluation<T> {
        let code = (error as? OpenFeatureError)?.errorCode() ?? .general
        return ProviderEvaluation(value: defaultValue, errorCode: code, errorMessage: "\(error)")
    }

    /// Starts the Wingify FME SDK with the stored initialization options.
    ///
    /// - Throws: ``OpenFeatureError/providerNotReadyError`` when initialization options are missing.
    ///   Throws ``OpenFeatureError/providerFatalError(message:)`` when the SDK initialization callback fails.
    func initializeWingifySDK() async throws {
        guard let initOptions else {
            throw OpenFeatureError.providerNotReadyError
        }
        try await withCheckedThrowingContinuation { continuation in
            WingifyFme.initialize(options: initOptions) { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let err):
                    continuation.resume(throwing: OpenFeatureError.providerFatalError(message: "\(err)"))
                }
            }
        }
    }

    /// Returns the Wingify FME instance used for flag evaluation.
    ///
    /// Uses the instance passed at initialization when one was provided. Otherwise returns the account instance that matches the configured account id and SDK key.
    ///
    /// - Returns: The Wingify FME instance for this provider.
    /// - Throws: ``OpenFeatureError/providerNotReadyError`` when no instance is available.
    func getWingifyInstanceOrThrow() throws -> WingifyFme {
        if let providedWingifyInstance {
            return providedWingifyInstance
        }
        // SDK supports multi-instance; prefer account-specific instance when available.
        if let instance = WingifyFme.getInstance(accountId: accountId, sdkKey: sdkKey) {
            return instance
        }
        throw OpenFeatureError.providerNotReadyError
    }

    /// Resolves the variable key from the flag key or the evaluation context.
    ///
    /// Prefers `explicitVariableKey` when it is non-empty. Otherwise reads the context attribute named `key`.
    ///
    /// - Parameters:
    ///   - explicitVariableKey: The variable key parsed from the flag key after the first dot.
    ///   - context: The evaluation context that may contain a `key` attribute.
    /// - Returns: The variable key, or `nil` when neither source provides one.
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

    /// Splits a flag key into a feature key and an optional variable key.
    ///
    /// Splits on the first dot so a variable key may contain additional dots.
    ///
    /// - Parameter key: The OpenFeature flag key.
    /// - Returns: The feature key and the variable key. The variable key is `nil` when `key` has no dot or the text after the dot is empty.
    func parseKey(_ key: String) -> (featureKey: String, variableKey: String?) {
        // Only split on the first '.', so variable keys may contain dots after.
        guard let dot = key.firstIndex(of: ".") else { return (key, nil) }
        let featureKey = String(key[..<dot])
        let variableKey = String(key[key.index(after: dot)...])
        return (featureKey, variableKey.isEmpty ? nil : variableKey)
    }

    /// Builds a Wingify user context from an OpenFeature evaluation context.
    ///
    /// The user id is the targeting key when it is non-empty, then the context attribute `id`.
    /// When both are empty and device-id fallback is enabled, the context omits the user id and asks the SDK to use the device identifier.
    /// A `customVariables` structure is sent as custom variables. A `variationTargetingVariables` structure is merged into those custom variables, because `WingifyUserContext.variationTargetingVariables` is not visible outside the Wingify FME module. Other attributes are sent as custom variables, except `id`, `key`, `featureKey`, `shouldUseDeviceIdAsUserId`, `customVariables`, `postSegmentationVariables`, and `variationTargetingVariables`.
    ///
    /// - Parameter context: The evaluation context to convert. Pass `nil` to use an empty context.
    /// - Returns: The user context passed to Wingify flag evaluation.
    /// - Throws: ``OpenFeatureError/targetingKeyMissingError`` when no user id is available and device-id fallback is disabled.
    func makeWingifyUserContext(from context: EvaluationContext?) throws -> WingifyUserContext {
        let ctx = context ?? WingifyEmptyEvaluationContext()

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

        let variationTargetingVariables = dictionary(from: attributes["variationTargetingVariables"]?.asStructure())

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
                "featureKey",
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
        let mergedCustomVariables = customVariables.merging(variationTargetingVariables) { current, _ in current }

        if !userId.isEmpty {
            return WingifyUserContext(
                id: userId,
                shouldUseDeviceIdAsUserId: shouldUseDeviceId,
                customVariables: mergedCustomVariables,
                postSegmentationVariables: postSegmentationVariables
            )
        }

        if shouldUseDeviceId {
            return WingifyUserContext(
                id: nil,
                shouldUseDeviceIdAsUserId: true,
                customVariables: mergedCustomVariables,
                postSegmentationVariables: postSegmentationVariables
            )
        }

        throw OpenFeatureError.targetingKeyMissingError
    }

    /// Converts the dictionaries returned by `GetFlag.getVariables()` into an OpenFeature list.
    ///
    /// Each dictionary becomes one structure in the list. Entries whose values cannot be converted are omitted.
    ///
    /// - Parameter variables: The variable dictionaries from the Wingify flag.
    /// - Returns: The OpenFeature list, or `nil` when the collection cannot be converted.
    func openFeatureValue(fromVariables variables: [[String: Any]]) -> Value? {
        anyToOpenFeatureValue(variables)
    }

    /// Converts an OpenFeature structure into a dictionary the Wingify SDK can store.
    func dictionary(from structure: [String: Value]?) -> [String: Any] {
        guard let structure else { return [:] }
        return structure.reduce(into: [:]) { partial, kv in
            if let any = openFeatureValueToAny(kv.value) {
                partial[kv.key] = any
            }
        }
    }

    /// Returns the evaluation context supplied by the caller, or the current OpenFeature context.
    ///
    /// - Parameter context: The context passed to a Wingify FME call. Pass `nil` to use the global OpenFeature context.
    /// - Returns: The context used to build the Wingify user.
    func resolvedEvaluationContext(_ context: EvaluationContext?) -> EvaluationContext? {
        context ?? OpenFeatureAPI.shared.getEvaluationContext()
    }

    /// Converts event properties or user attributes into values the Wingify SDK can store.
    ///
    /// OpenFeature ``Value`` entries are converted. Other values are passed through. Null OpenFeature values are omitted.
    ///
    /// - Parameter properties: The dictionary to convert. Pass `nil` to send an empty dictionary.
    /// - Returns: The dictionary passed to Wingify FME.
    func sdkProperties(from properties: [String: Any]?) -> [String: Any] {
        guard let properties else { return [:] }
        return properties.reduce(into: [:]) { partial, kv in
            if let value = kv.value as? Value {
                if let any = openFeatureValueToAny(value) {
                    partial[kv.key] = any
                }
            } else {
                partial[kv.key] = kv.value
            }
        }
    }

    /// Resolves a feature flag and blocks the calling thread until the SDK callback returns or the flag timeout elapses.
    ///
    /// Call this from a background thread. A call on the main thread freezes the UI for up to ``WingifyFMEProviderOptions/flagResolutionTimeout`` seconds.
    ///
    /// - Parameters:
    ///   - wingify: The Wingify FME instance that evaluates the flag.
    ///   - featureKey: The Wingify feature key.
    ///   - userContext: The user context for this evaluation.
    /// - Returns: The resolved flag.
    /// - Throws: ``OpenFeatureError/generalError(message:)`` when resolution times out or the SDK returns no flag.
    func resolveFlagSynchronously(wingify: WingifyFme, featureKey: String, userContext: WingifyUserContext) throws -> GetFlag {
        let semaphore = DispatchSemaphore(value: 0)
        var resultFlag: GetFlag?

        wingify.getFlag(featureKey: featureKey, context: userContext) { flag in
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

/// An evaluation context with no targeting key and no attributes.
private final class WingifyEmptyEvaluationContext: EvaluationContext {
    private var targetingKey: String = ""

    /// Returns the targeting key, which is always empty.
    func getTargetingKey() -> String { targetingKey }

    /// Stores a targeting key on this context.
    ///
    /// - Parameter targetingKey: The targeting key to store.
    func setTargetingKey(targetingKey: String) { self.targetingKey = targetingKey }

    /// Returns this context.
    ///
    /// - Returns: This context instance.
    func deepCopy() -> EvaluationContext { self }

    /// Returns the attribute names stored on this context.
    ///
    /// - Returns: An empty set.
    func keySet() -> Set<String> { [] }

    /// Returns the attribute value for a key.
    ///
    /// - Parameter key: The attribute name to look up.
    /// - Returns: `nil` because this context stores no attributes.
    func getValue(key: String) -> Value? { nil }

    /// Returns the attributes as OpenFeature values.
    ///
    /// - Returns: An empty dictionary.
    func asMap() -> [String: Value] { [:] }

    /// Returns the attributes as hashable objects.
    ///
    /// - Returns: An empty dictionary.
    func asObjectMap() -> [String: AnyHashable?] { [:] }
}

/// Converts an OpenFeature value into a value the Wingify SDK can store.
///
/// - Parameter value: The OpenFeature value to convert.
/// - Returns: The converted value, or `nil` when `value` is null.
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

/// Converts a Wingify SDK value into an OpenFeature value.
///
/// Supports Booleans, strings, integers, floating-point numbers, dates, arrays, and string-keyed dictionaries.
///
/// - Parameter any: The SDK value to convert.
/// - Returns: The OpenFeature value, or `nil` when the type is unsupported.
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

