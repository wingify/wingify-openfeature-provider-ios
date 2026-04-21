# VWO OpenFeature Provider (iOS / Swift)

OpenFeature provider for [VWO FME iOS SDK](https://github.com/wingify/vwo-fme-ios-sdk).

This package lets you use VWO flags through the OpenFeature Swift API.

## Requirements

- iOS 14+
- macOS 11+
- tvOS 14+
- watchOS 7+
- Swift 5.9+

## Installation

Add dependency in your app `Package.swift`:

```swift
.package(url: "https://github.com/wingify/vwo-openfeature-provider-ios.git", from: "0.1.0")
```

Then add product dependency to your target:

```swift
.product(name: "VWOOpenFeatureProvider", package: "vwo-openfeature-provider-ios")
```

## Quick setup

```swift
import OpenFeature
import VWOOpenFeatureProvider

let sdkKey = "YOUR_VWO_SDK_KEY"
let accountId = 123456

let config = VWOFMEProviderConfig(
    sdkKey: sdkKey,
    accountId: accountId,
    logLevel: .debug,
    logPrefix: "VWO-OF"
)

let provider = VWOFMEProvider(config: config)

Task {
    await OpenFeatureAPI.shared.setProviderAndWait(provider: provider)

    let client = OpenFeatureAPI.shared.getClient()
    let enabled = client.getBooleanValue(key: "my_feature_key", defaultValue: false)
    print("enabled=\(enabled)")
}
```

## Flag key format

- Boolean evaluation: `featureKey`
  - Example: `client.getBooleanValue(key: "checkout_redesign", defaultValue: false)`
- String/Int/Double/Object evaluation: `featureKey.variableKey`
  - Example: `client.getStringValue(key: "checkout_redesign.cta_text", defaultValue: "Buy")`
- Alternative for typed values: `featureKey` + context attribute `key`
  - Example context attribute: `"key": .string("cta_text")`

## Context mapping

OpenFeature `EvaluationContext` is mapped to VWO as:

- `targetingKey` -> `VWOUserContext.id`
- If `targetingKey` is empty, `id` attribute is used as fallback user id
- `attributes` -> `VWOUserContext.customVariables`
- `customVariables` attribute (structure) is supported explicitly
- `postSegmentationVariables` attribute (list of strings) is supported
- `shouldUseDeviceIdAsUserId` attribute (boolean) is supported

If `targetingKey` is empty, provider uses device-id based user id when `useDeviceIdWhenTargetingKeyEmpty` is `true` (default).

## Using pre-initialized VWO instance

If your app initializes VWO separately, pass that instance directly:

```swift
import VWO_FME

let alreadyInitializedVwo: VWOFme = ...
let provider = VWOFMEProvider(vwo: alreadyInitializedVwo)
await OpenFeatureAPI.shared.setProviderAndWait(provider: provider)
```

## Open in Xcode

Open the package directly:

- `File -> Open... -> Package.swift`

