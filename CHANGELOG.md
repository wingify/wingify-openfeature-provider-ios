# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-04-07

### Added

- Initial `VWOOpenFeatureProvider` Swift package setup.
- `VWOFMEProvider` implementation for OpenFeature `FeatureProvider`.
- Mapping from OpenFeature evaluation context to VWO user context.
- Boolean, string, integer, double, and object flag evaluation support.
- OpenFeature tracking integration to VWO `trackEvent`.
- Initial unit test for provider construction.
- Support for pre-initialized VWO instance via `VWOFMEProvider(vwo:)`.
- Typed variable lookup fallback via context attribute `key` when `featureKey.variableKey` is not used.
- Additional context mappings: `id`, `shouldUseDeviceIdAsUserId`, `customVariables`, and `postSegmentationVariables`.
