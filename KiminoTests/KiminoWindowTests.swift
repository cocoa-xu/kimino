import AppKit
import XCTest

@testable import kimino

@MainActor
final class KiminoWindowTests: XCTestCase {
  func testWindowSupportsProportionalScalingFromTwentyToOneHundredPercent() {
    let window = KiminoWindow(
      contentRect: NSRect(origin: .zero, size: KiminoWindow.maximumContentSize),
      styleMask: .borderless,
      backing: .buffered,
      defer: false
    )

    XCTAssertTrue(window.styleMask.contains(.resizable))
    XCTAssertEqual(window.contentAspectRatio, KiminoWindow.maximumContentSize)
    XCTAssertEqual(
      window.contentMinSize.width,
      KiminoWindow.maximumContentSize.width * 0.2,
      accuracy: 0.001
    )
    XCTAssertEqual(
      window.contentMinSize.height,
      KiminoWindow.maximumContentSize.height * 0.2,
      accuracy: 0.001
    )
    XCTAssertEqual(window.contentMaxSize, KiminoWindow.maximumContentSize)
  }

  func testViewKeepsItsDesignCoordinateSpaceWhenResized() {
    let view = KiminoView(
      frame: NSRect(origin: .zero, size: KiminoWindow.maximumContentSize)
    )

    view.setFrameSize(KiminoWindow.minimumContentSize)

    XCTAssertEqual(view.frame.size, KiminoWindow.minimumContentSize)
    XCTAssertEqual(view.bounds.size, KiminoWindow.maximumContentSize)
  }
}
