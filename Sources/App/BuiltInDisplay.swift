import CoreGraphics
import Foundation

/// Reads the brightness of the Mac's built-in display, which macOS adjusts from its light sensor.
/// macOS has no public way to do this, so the function is looked up while the app runs. If a macOS
/// update removes it, reading fails and the rest of the app keeps working.
enum BuiltInDisplay {
    typealias Reader = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32

    private static let reader = findReader(named: "DisplayServicesGetBrightness")

    static func findReader(named name: String) -> Reader? {
        let path = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"
        guard let library = dlopen(path, RTLD_LAZY), let symbol = dlsym(library, name) else { return nil }
        return unsafeBitCast(symbol, to: Reader.self)
    }

    /// The level from 0 to 100, or nil if the lid is closed, the display is asleep or reading fails.
    static func brightness() -> Double? {
        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard let reader,
              CGGetOnlineDisplayList(UInt32(displays.count), &displays, &count) == .success,
              let display = displays.prefix(Int(count)).first(where: { CGDisplayIsBuiltin($0) != 0 }),
              CGDisplayIsAsleep(display) == 0
        else { return nil }

        var level: Float = 0
        guard reader(display, &level) == 0, (0...1).contains(level) else { return nil }
        return Double(level) * 100
    }
}
