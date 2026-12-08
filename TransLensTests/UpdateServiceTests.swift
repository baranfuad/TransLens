import XCTest
@testable import TransLens

@MainActor
final class UpdateServiceTests: XCTestCase {
    
    func testGetCurrentVersion() {
        let version = UpdateService.shared.getCurrentVersion()
        XCTAssertFalse(version.isEmpty)
    }
    
    func testCompareVersions() {
        let r1 = UpdateService.compareVersions("1.0.0", "1.0.0")
        XCTAssertEqual(r1, 0)

        let r2 = UpdateService.compareVersions("1.0.0", "2.0.0")
        XCTAssertEqual(r2, -1)

        let r3 = UpdateService.compareVersions("2.0.0", "1.0.0")
        XCTAssertEqual(r3, 1)
    }
}