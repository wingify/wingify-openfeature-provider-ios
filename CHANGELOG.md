# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.0] - 2026-12-22

### Added

- Public `trackEvent` and `setAttribute` methods on `WingifyFMEProvider`. They map to Wingify FME and use the current OpenFeature evaluation context when no context is passed.

## [1.0.0] - 2026-09-30

First release of the OpenFeature provider for the Wingify FME iOS SDK. Evaluate boolean, string, integer, double, and object flags through OpenFeature. The provider maps the evaluation context to a Wingify user and reads each flag with `WingifyFme.getFlag`.

```swift
import OpenFeature
import WingifyOpenFeatureProvider

let config = WingifyFMEProviderConfig(
    sdkKey: "YOUR_WINGIFY_SDK_KEY",
    accountId: 123456
)
let provider = WingifyFMEProvider(config: config)

Task {
    await OpenFeatureAPI.shared.setProviderAndWait(provider: provider)

    let context = MutableContext(targetingKey: "user_123")
    await OpenFeatureAPI.shared.setEvaluationContextAndWait(evaluationContext: context)

    let client = OpenFeatureAPI.shared.getClient()
    let enabled = client.getBooleanValue(key: "my_feature_key", defaultValue: false)
    let cta = client.getStringValue(key: "my_feature_key.cta_text", defaultValue: "Buy")
    print("enabled=\(enabled) cta=\(cta)")
}
```
