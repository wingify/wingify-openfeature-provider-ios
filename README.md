# Wingify OpenFeature Provider (iOS / Swift)

OpenFeature provider for [Wingify FME iOS SDK](https://github.com/wingify/vwo-fme-ios-sdk).

This package lets you use Wingify flags through the OpenFeature Swift API.

## Requirements

- iOS 14+
- macOS 11+
- tvOS 14+
- watchOS 7+
- Swift 5.9+

## Installation

### Swift Package Manager

Add dependency in your app `Package.swift`:

```swift
.package(url: "https://github.com/wingify/vwo-openfeature-provider-ios.git", from: "1.0.0")
```

Then add product dependency to your target:

```swift
.product(name: "WingifyOpenFeatureProvider", package: "WingifyOpenFeatureProvider")
```

### CocoaPods

```ruby
pod 'WingifyOpenFeatureProvider', '~> 1.0.0'
```

## Quick setup

```swift
import OpenFeature
import WingifyOpenFeatureProvider

let sdkKey = "YOUR_WINGIFY_SDK_KEY"
let accountId = 123456

let config = WingifyFMEProviderConfig(
    sdkKey: sdkKey,
    accountId: accountId,
    logLevel: .debug,
    logPrefix: "Wingify-OF"
)

let provider = WingifyFMEProvider(config: config)

Task {
    await OpenFeatureAPI.shared.setProviderAndWait(provider: provider)

    let client = OpenFeatureAPI.shared.getClient()
    let context = MutableContext(
        targetingKey: "user_123",
        structure: MutableStructure(attributes: ["plan": .string("free")])
    )
    OpenFeatureAPI.shared.setEvaluationContext(evaluationContext: context)

    let enabled = client.getBooleanValue(key: "my_feature_key", defaultValue: false)
    print("enabled=\(enabled)")
}
```

Flag reads block the calling thread until Wingify FME responds, or until `flagResolutionTimeout` (2 seconds by default). Call `getBooleanValue` and the other getters from a background thread.

## Flag key format

- Boolean evaluation: `featureKey`
  - Example: `client.getBooleanValue(key: "checkout_redesign", defaultValue: false)`
- String/Int/Double evaluation: `featureKey.variableKey`
  - Example: `client.getStringValue(key: "checkout_redesign.cta_text", defaultValue: "Buy")`
- All variables: `client.getObjectValue()`
  - Set the context attribute `featureKey` to the Wingify feature key first.
  - The result is a list. Each item has `key`, `value`, `type`, and `id`.
  - The same list is returned by `client.getObjectValue(key: "checkout_redesign")`.
- One JSON variable: `featureKey.variableKey`
  - Example: `client.getObjectValue(key: "checkout_redesign.banner", defaultValue: .structure([:]))`
- Alternative for one typed value: `featureKey` + context attribute `key`
  - Example context attribute: `"key": .string("cta_text")`

## Context mapping

OpenFeature `EvaluationContext` is mapped to Wingify as:

- `targetingKey` -> `WingifyUserContext.id`
- If `targetingKey` is empty, `id` attribute is used as fallback user id
- `attributes` -> `WingifyUserContext.customVariables`
- `customVariables` attribute (structure) is supported explicitly
- `postSegmentationVariables` attribute (list of strings) is supported
- `variationTargetingVariables` attribute (structure) is merged into `customVariables`. Wingify FME does not expose `WingifyUserContext.variationTargetingVariables` outside the SDK.
- `shouldUseDeviceIdAsUserId` attribute (boolean) is supported
- `featureKey` attribute (string) selects the feature for `client.getObjectValue()`. It is not sent as a custom variable.

If `targetingKey` is empty, provider uses device-id based user id when `useDeviceIdWhenTargetingKeyEmpty` is `true` (default).

## Using a pre-initialized Wingify instance

If your app initializes Wingify separately, pass that instance directly:

```swift
import Wingify_FME

let alreadyInitializedWingify: WingifyFme = ...
let provider = WingifyFMEProvider(wingify: alreadyInitializedWingify)
await OpenFeatureAPI.shared.setProviderAndWait(provider: provider)
```

## Open in Xcode

Open the package directly:

- `File -> Open... -> Package.swift`
