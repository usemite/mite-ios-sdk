import XCTest
@testable import Mite
#if canImport(UIKit)
import UIKit
#endif

final class AssistiveTechTests: XCTestCase {
    func testEncodesEveryKeyIncludingNulls() throws {
        let data = try JSONEncoder().encode(AssistiveTech(screen_reader: true))
        let json = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        XCTAssertEqual(json.count, 7)
        XCTAssertEqual(json["screen_reader"] as? Bool, true)
        XCTAssertTrue(json["font_scale"] is NSNull)
    }

    #if canImport(UIKit)
    func testFontScaleMapping() {
        XCTAssertEqual(AssistiveTechSettings.fontScale(for: .large), 1.0)
        XCTAssertEqual(AssistiveTechSettings.fontScale(for: .extraSmall), 0.82)
        XCTAssertEqual(AssistiveTechSettings.fontScale(for: .extraExtraExtraLarge), 1.35)
        XCTAssertEqual(AssistiveTechSettings.fontScale(for: .accessibilityMedium), 1.65)
        XCTAssertEqual(
            AssistiveTechSettings.fontScale(for: .accessibilityExtraExtraExtraLarge),
            3.12
        )
        XCTAssertNil(AssistiveTechSettings.fontScale(for: .unspecified))
    }

    func testEveryAccessibilitySizeCrossesTheLargeTextThreshold() {
        let sizes: [UIContentSizeCategory] = [
            .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge,
            .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge,
        ]
        for size in sizes {
            XCTAssertGreaterThanOrEqual(AssistiveTechSettings.fontScale(for: size) ?? 0, 1.5)
        }
        XCTAssertLessThan(
            AssistiveTechSettings.fontScale(for: .extraExtraExtraLarge) ?? 99,
            1.5
        )
    }
    #else
    @MainActor
    func testSystemReaderIsAllNullsWithoutUIKit() {
        XCTAssertEqual(AssistiveTechSettings.read(), .unavailable)
    }
    #endif
}
