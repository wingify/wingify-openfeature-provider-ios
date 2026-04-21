import XCTest
@testable import VWOOpenFeatureProvider

final class VWOFMEProviderTests: XCTestCase {
    func testProviderConstruction() {
        let config = VWOFMEProviderConfig(sdkKey: "sdk-key", accountId: 123)
        let provider = VWOFMEProvider(config: config)

        XCTAssertNotNil(provider.metadata.name)
    }
}

