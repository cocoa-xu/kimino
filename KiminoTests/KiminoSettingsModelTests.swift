import AppKit
import XCTest

@testable import kimino

@MainActor
final class KiminoSettingsModelTests: XCTestCase {
  func testSettingsAppearanceMapsToColorSchemes() {
    XCTAssertEqual(KiminoSettingsAppearance.default, .dark)
    XCTAssertNil(KiminoSettingsAppearance.system.colorScheme)
    XCTAssertEqual(KiminoSettingsAppearance.light.colorScheme, .light)
    XCTAssertEqual(KiminoSettingsAppearance.dark.colorScheme, .dark)
  }

  func testReloadSelectsTheFirstClock() throws {
    let london = try XCTUnwrap(Clock(timezone: "Europe/London", color: .systemYellow))
    let tokyo = try XCTUnwrap(Clock(timezone: "Asia/Tokyo", color: .systemPink))
    let model = KiminoSettingsModel()

    model.reload(from: [london, tokyo])

    XCTAssertEqual(model.clocks.map(\.timezone), ["Europe/London", "Asia/Tokyo"])
    XCTAssertEqual(model.selectedClockID, model.clocks.first?.id)
  }

  func testAddingAClockSelectsIt() {
    let model = KiminoSettingsModel()

    model.addClock()

    XCTAssertEqual(model.clocks.count, 1)
    XCTAssertEqual(model.clocks.first?.timezone, "Europe/London")
    XCTAssertEqual(model.selectedClockID, model.clocks.first?.id)
  }

  func testRemovingAClockKeepsAtLeastOne() {
    let model = KiminoSettingsModel()
    model.addClock()

    model.removeSelectedClock()

    XCTAssertEqual(model.clocks.count, 1)
    XCTAssertEqual(model.selectedClockID, model.clocks.first?.id)
  }

  func testRemovingTheSelectedClockChoosesItsNeighbor() {
    let model = KiminoSettingsModel()
    model.addClock()
    model.addClock()
    let removedID = model.selectedClockID

    model.removeSelectedClock()

    XCTAssertEqual(model.clocks.count, 1)
    XCTAssertNotEqual(model.selectedClockID, removedID)
    XCTAssertEqual(model.selectedClockID, model.clocks.first?.id)
  }

  func testDraftCreatesAClockWithTheSelectedTimeZone() {
    let draft = ClockDraft(timezone: "Asia/Tokyo", color: .red)

    let clock = draft.makeClock()

    XCTAssertEqual(clock.timezone, "Asia/Tokyo")
  }

  func testClockArchiveRoundTrip() throws {
    let clock = try XCTUnwrap(Clock(timezone: "Asia/Tokyo", color: .systemPink))

    let data = try XCTUnwrap(AppDelegate.archiveClocks(clocks: [clock]).first)
    let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
    unarchiver.requiresSecureCoding = true
    let decoded = try XCTUnwrap(
      unarchiver.decodeObject(of: Clock.self, forKey: NSKeyedArchiveRootObjectKey)
    )
    unarchiver.finishDecoding()

    XCTAssertEqual(decoded.timezone, "Asia/Tokyo")
    XCTAssertEqual(decoded.color, NSColor.systemPink)
  }
}
