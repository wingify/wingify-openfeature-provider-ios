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

import OpenFeature
import XCTest
@testable import WingifyOpenFeatureProvider

/// Tests for provider construction, flag-key parsing, evaluation errors, and user-context mapping.
final class WingifyFMEProviderTests: XCTestCase {
    /// Creates a provider that has not initialized the Wingify SDK.
    ///
    /// - Parameter useDeviceIdWhenTargetingKeyEmpty: Pass `true` to use the device identifier when the targeting key and context `id` are empty. The default is `true`.
    /// - Returns: A provider configured with a placeholder SDK key and account id.
    private func makeProvider(useDeviceIdWhenTargetingKeyEmpty: Bool = true) -> WingifyFMEProvider {
        let config = WingifyFMEProviderConfig(sdkKey: "sdk-key", accountId: 123)
        let options = WingifyFMEProviderOptions(
            useDeviceIdWhenTargetingKeyEmpty: useDeviceIdWhenTargetingKeyEmpty
        )
        return WingifyFMEProvider(config: config, providerOptions: options)
    }

    /// Verifies that a newly created provider reports the default metadata name.
    func testProviderConstruction() {
        let provider = makeProvider()

        XCTAssertEqual(provider.metadata.name, "wingify-openfeature-provider-ios")
    }

    /// Verifies that a flag key splits into a feature key and a variable key on the first dot.
    func testParseKeySplitsOnFirstDot() {
        let parsed = makeProvider().parseKey("checkout.cta.text")

        XCTAssertEqual(parsed.featureKey, "checkout")
        XCTAssertEqual(parsed.variableKey, "cta.text")
    }

    /// Verifies that a flag key with no dot is treated as a feature key only.
    func testParseKeyWithoutDotHasNoVariableKey() {
        let parsed = makeProvider().parseKey("checkout")

        XCTAssertEqual(parsed.featureKey, "checkout")
        XCTAssertNil(parsed.variableKey)
    }

    /// Verifies that an object evaluation without a variable key asks the SDK for the flag instead of returning `parseError`.
    func testObjectEvaluationWithoutVariableKeyDoesNotParseError() throws {
        let evaluation = try makeProvider().getObjectEvaluation(
            key: "checkout",
            defaultValue: .structure([:]),
            context: nil
        )

        XCTAssertEqual(evaluation.value, .structure([:]))
        XCTAssertEqual(evaluation.errorCode, .providerNotReady)
    }

    /// Verifies that variable dictionaries become an OpenFeature list of structures.
    func testAllVariablesConvertToOpenFeatureList() {
        let value = makeProvider().openFeatureValue(fromVariables: [
            ["key": "cta", "value": "Buy", "type": "string", "id": 1],
            ["key": "config", "value": ["color": "red"], "type": "json", "id": 2]
        ])

        XCTAssertEqual(
            value,
            .list([
                .structure([
                    "key": .string("cta"),
                    "value": .string("Buy"),
                    "type": .string("string"),
                    "id": .integer(1)
                ]),
                .structure([
                    "key": .string("config"),
                    "value": .structure(["color": .string("red")]),
                    "type": .string("json"),
                    "id": .integer(2)
                ])
            ])
        )
    }

    /// Verifies that a string evaluation without a variable key returns the default value and `parseError`.
    func testMissingVariableKeyReturnsParseError() throws {
        let evaluation = try makeProvider().getStringEvaluation(
            key: "checkout",
            defaultValue: "Buy",
            context: nil
        )

        XCTAssertEqual(evaluation.value, "Buy")
        XCTAssertEqual(evaluation.errorCode, .parseError)
    }

    /// Verifies that a flag read before SDK initialization returns the default value and `providerNotReady`.
    func testUninitializedEvaluationPreservesProviderNotReady() throws {
        let context = MutableContext(targetingKey: "user_123")
        let evaluation = try makeProvider().getBooleanEvaluation(
            key: "checkout",
            defaultValue: false,
            context: context
        )

        XCTAssertFalse(evaluation.value)
        XCTAssertEqual(evaluation.errorCode, .providerNotReady)
    }

    /// Verifies that a targeting key supplies the user id when device-id fallback is disabled.
    func testTargetingKeySatisfiesUserIdWhenDeviceFallbackDisabled() {
        let provider = makeProvider(useDeviceIdWhenTargetingKeyEmpty: false)
        let context = MutableContext(targetingKey: "user_123")

        XCTAssertNoThrow(try provider.makeWingifyUserContext(from: context))
    }

    /// Verifies that the context `id` attribute supplies the user id when the targeting key is empty.
    func testIdAttributeSatisfiesUserIdWhenTargetingKeyEmpty() {
        let provider = makeProvider(useDeviceIdWhenTargetingKeyEmpty: false)
        let context = MutableContext(attributes: ["id": .string("user_from_attribute")])

        XCTAssertNoThrow(try provider.makeWingifyUserContext(from: context))
    }

    /// Verifies that context mapping throws `targetingKeyMissingError` when no user id exists and device-id fallback is disabled.
    func testMissingUserIdThrowsWhenDeviceFallbackDisabled() {
        let provider = makeProvider(useDeviceIdWhenTargetingKeyEmpty: false)

        XCTAssertThrowsError(try provider.makeWingifyUserContext(from: MutableContext())) { error in
            XCTAssertEqual(error as? OpenFeatureError, .targetingKeyMissingError)
        }
    }

    /// Verifies that an empty targeting key is accepted when device-id fallback is enabled.
    func testEmptyTargetingKeyUsesDeviceIdFallback() {
        let provider = makeProvider(useDeviceIdWhenTargetingKeyEmpty: true)

        XCTAssertNoThrow(try provider.makeWingifyUserContext(from: MutableContext()))
    }

    /// Verifies that a `variationTargetingVariables` structure still produces a user context and converts to a dictionary.
    func testVariationTargetingVariablesDoNotBlockContextMapping() throws {
        let provider = makeProvider(useDeviceIdWhenTargetingKeyEmpty: false)
        let variables = MutableStructure()
        variables.add(key: "country", value: .string("IN"))
        let context = MutableContext(
            targetingKey: "user_123",
            structure: MutableStructure(attributes: [
                "variationTargetingVariables": .structure(variables.asMap())
            ])
        )

        XCTAssertNoThrow(try provider.makeWingifyUserContext(from: context))
        XCTAssertEqual(
            provider.dictionary(from: variables.asMap())["country"] as? String,
            "IN"
        )
    }

    /// Verifies that tracking an event before SDK initialization throws `providerNotReadyError`.
    func testTrackEventThrowsWhenProviderNotReady() {
        let context = MutableContext(targetingKey: "user_123")

        XCTAssertThrowsError(
            try makeProvider().trackEvent(
                eventName: "purchase_completed",
                context: context,
                eventProperties: ["cartvalue": 10]
            )
        ) { error in
            XCTAssertEqual(error as? OpenFeatureError, .providerNotReadyError)
        }
    }

    /// Verifies that setting an attribute before SDK initialization throws `providerNotReadyError`.
    func testSetAttributeThrowsWhenProviderNotReady() {
        let context = MutableContext(targetingKey: "user_123")

        XCTAssertThrowsError(
            try makeProvider().setAttribute(
                attributes: ["plan": "premium"],
                context: context
            )
        ) { error in
            XCTAssertEqual(error as? OpenFeatureError, .providerNotReadyError)
        }
    }

    /// Verifies that OpenFeature values in event properties and attributes convert to SDK values.
    func testSdkPropertiesConvertOpenFeatureValues() {
        let properties = makeProvider().sdkProperties(from: [
            "cartvalue": Value.integer(10),
            "plan": "premium",
            "enabled": Value.boolean(true),
            "skipped": Value.null
        ])

        XCTAssertEqual(properties["cartvalue"] as? Int64, 10)
        XCTAssertEqual(properties["plan"] as? String, "premium")
        XCTAssertEqual(properties["enabled"] as? Bool, true)
        XCTAssertNil(properties["skipped"])
    }

    /// Verifies that a `nil` properties dictionary becomes an empty SDK dictionary.
    func testNilSdkPropertiesBecomeEmptyDictionary() {
        XCTAssertTrue(makeProvider().sdkProperties(from: nil).isEmpty)
    }

    /// Verifies that a caller-supplied evaluation context is used instead of the global OpenFeature context.
    func testResolvedEvaluationContextPrefersCallerContext() {
        let callerContext = MutableContext(targetingKey: "caller_user")

        XCTAssertEqual(
            makeProvider().resolvedEvaluationContext(callerContext)?.getTargetingKey(),
            "caller_user"
        )
    }
}
