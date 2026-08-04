import AppKit
import Foundation

final class Clock: NSObject, NSSecureCoding {
    static let supportsSecureCoding = true

    var timezone: String
    var color: NSColor

    private enum PropertyKey {
        static let timezone = "timezone"
        static let color = "color"
    }

    init?(timezone: String, color: NSColor) {
        guard !timezone.isEmpty else { return nil }
        self.timezone = timezone
        self.color = color
        super.init()
    }

    func encode(with coder: NSCoder) {
        coder.encode(timezone, forKey: PropertyKey.timezone)
        coder.encode(color, forKey: PropertyKey.color)
    }

    required convenience init?(coder: NSCoder) {
        guard
            let timezone = coder.decodeObject(of: NSString.self, forKey: PropertyKey.timezone) as String?,
            let color = Self.decodeColor(from: coder)
        else { return nil }

        self.init(timezone: timezone, color: color)
    }

    private static func decodeColor(from coder: NSCoder) -> NSColor? {
        if let color = coder.decodeObject(of: NSColor.self, forKey: PropertyKey.color) {
            return color
        }
        guard let data = coder.decodeObject(of: NSData.self, forKey: PropertyKey.color) as Data?
        else { return nil }

        guard let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        unarchiver.requiresSecureCoding = false
        defer { unarchiver.finishDecoding() }
        return unarchiver.decodeObject(of: NSColor.self, forKey: NSKeyedArchiveRootObjectKey)
    }
}
