import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// The reporter's assistive-technology settings, sent as `assistive_tech` on a
/// bug report. A value the SDK cannot read is `nil` and encodes as an explicit
/// JSON `null`, never `false`: the platform treats "unknown" and "off"
/// differently.
struct AssistiveTech: Encodable, Equatable, Sendable {
    var screen_reader: Bool?
    var reduce_motion: Bool?
    var bold_text: Bool?
    var grayscale: Bool?
    var invert_colors: Bool?
    var reduce_transparency: Bool?
    var font_scale: Double?

    /// Every field unknown. Sent on platforms without UIKit.
    static let unavailable = AssistiveTech()

    private enum CodingKeys: String, CodingKey {
        case screen_reader, reduce_motion, bold_text, grayscale
        case invert_colors, reduce_transparency, font_scale
    }

    /// Spelled out because the synthesized encoder drops `nil` keys, and the
    /// contract wants every key present.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(screen_reader, forKey: .screen_reader)
        try container.encode(reduce_motion, forKey: .reduce_motion)
        try container.encode(bold_text, forKey: .bold_text)
        try container.encode(grayscale, forKey: .grayscale)
        try container.encode(invert_colors, forKey: .invert_colors)
        try container.encode(reduce_transparency, forKey: .reduce_transparency)
        try container.encode(font_scale, forKey: .font_scale)
    }
}

/// Reads the settings on the main actor. Injected into `MiteClient` so tests
/// never touch UIKit.
typealias AssistiveTechReader = @MainActor @Sendable () -> AssistiveTech

/// Reads the live system settings.
///
/// The client reads at submission time instead of caching and observing
/// `UIAccessibility` notifications. A read is a handful of property loads, a
/// report is rare, and a read at that moment is current by construction. A
/// cache would add observers to remove and a stale window to reason about.
enum AssistiveTechSettings {
    @MainActor
    static func read() -> AssistiveTech {
        #if canImport(UIKit)
        return AssistiveTech(
            screen_reader: UIAccessibility.isVoiceOverRunning,
            reduce_motion: UIAccessibility.isReduceMotionEnabled,
            bold_text: UIAccessibility.isBoldTextEnabled,
            grayscale: UIAccessibility.isGrayscaleEnabled,
            invert_colors: UIAccessibility.isInvertColorsEnabled,
            reduce_transparency: UIAccessibility.isReduceTransparencyEnabled,
            font_scale: fontScale(
                for: UIScreen.main.traitCollection.preferredContentSizeCategory
            )
        )
        #else
        return .unavailable
        #endif
    }

    #if canImport(UIKit)
    /// Maps the preferred content size category to a multiplier of the `large`
    /// default. Each value is Apple's body text size for the category divided
    /// by the 17 pt body size at `large`, rounded to two places:
    ///
    ///     category                          body pt   scale
    ///     extraSmall                           14      0.82
    ///     small                                15      0.88
    ///     medium                               16      0.94
    ///     large (default)                      17      1.00
    ///     extraLarge                           19      1.12
    ///     extraExtraLarge                      21      1.24
    ///     extraExtraExtraLarge                 23      1.35
    ///     accessibilityMedium                  28      1.65
    ///     accessibilityLarge                   33      1.94
    ///     accessibilityExtraLarge              40      2.35
    ///     accessibilityExtraExtraLarge         47      2.76
    ///     accessibilityExtraExtraExtraLarge    53      3.12
    ///
    /// Every accessibility size is at or above 1.5, the platform's large-text
    /// threshold. `unspecified` and unknown categories map to `nil`.
    static func fontScale(for category: UIContentSizeCategory) -> Double? {
        switch category {
        case .extraSmall: return 0.82
        case .small: return 0.88
        case .medium: return 0.94
        case .large: return 1.0
        case .extraLarge: return 1.12
        case .extraExtraLarge: return 1.24
        case .extraExtraExtraLarge: return 1.35
        case .accessibilityMedium: return 1.65
        case .accessibilityLarge: return 1.94
        case .accessibilityExtraLarge: return 2.35
        case .accessibilityExtraExtraLarge: return 2.76
        case .accessibilityExtraExtraExtraLarge: return 3.12
        default: return nil
        }
    }
    #endif
}
