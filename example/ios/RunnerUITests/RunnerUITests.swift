import XCTest

final class RunnerUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testSystemPermissionsPreflight() {
    let app = XCUIApplication()
    app.launchEnvironment["TIRTC_FLUTTER_IOS_PERMISSION_PREFLIGHT"] = "1"
    app.launch()
    XCTAssertTrue(
      app.wait(for: .runningForeground, timeout: 10.0),
      "Flutter Example did not reach the foreground for permission preparation"
    )

    let deadline = Date().addingTimeInterval(60.0)
    var allowedCount = 0
    var quietSince: Date?
    while Date() < deadline {
      if dismissPermissionAlert(app) {
        allowedCount += 1
        quietSince = nil
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        continue
      }

      if quietSince == nil {
        quietSince = Date()
      }
      if allowedCount >= 4, Date().timeIntervalSince(quietSince!) >= 2.0 {
        break
      }
      if app.state != .runningForeground {
        app.activate()
      }
      RunLoop.current.run(until: Date().addingTimeInterval(0.25))
    }

    XCTAssertGreaterThanOrEqual(
      allowedCount,
      4,
      "Expected Local Network, camera, microphone, and Photos add-only permissions to be handled before the smoke"
    )
    XCTAssertFalse(
      permissionAlert(app).exists,
      "A system permission alert remained visible after the preflight"
    )
    XCTAssertTrue(
      app.wait(for: .runningForeground, timeout: 5.0),
      "Flutter Example did not return to the foreground after permission preparation"
    )
    print("TIRTC_IOS_PERMISSION_PREFLIGHT_RESULT status=passed allowed_count=\(allowedCount)")
    app.terminate()
  }

  @MainActor
  private func dismissPermissionAlert(_ app: XCUIApplication) -> Bool {
    let alert = permissionAlert(app)
    guard alert.waitForExistence(timeout: 0.35) else {
      return false
    }
    for title in Self.preferredAllowButtonTitles {
      let button = alert.buttons[title].firstMatch
      if button.exists {
        button.tap()
        print("TIRTC_IOS_PERMISSION_ALLOWED title=\(title)")
        return true
      }
    }
    for button in alert.buttons.allElementsBoundByIndex where Self.isAllowLabel(button.label) {
      button.tap()
      print("TIRTC_IOS_PERMISSION_ALLOWED title=\(button.label)")
      return true
    }
    XCTFail("System permission alert did not expose an allow action: \(alert.debugDescription)")
    return false
  }

  @MainActor
  private func permissionAlert(_ app: XCUIApplication) -> XCUIElement {
    let springBoardAlert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
    if springBoardAlert.exists {
      return springBoardAlert
    }
    return app.alerts.firstMatch
  }

  private static let preferredAllowButtonTitles = [
    "Allow",
    "Allow Full Access",
    "Allow Once",
    "Allow While Using App",
    "Wi-Fi & Cellular Data",
    "WLAN & Cellular Data",
    "OK",
    "Continue",
    "允许",
    "允许完全访问",
    "允许一次",
    "使用 App 时允许",
    "无线局域网与蜂窝网络",
    "好",
    "继续",
  ]

  private static func isAllowLabel(_ label: String) -> Bool {
    let normalized = label.lowercased()
    if normalized.contains("deny")
      || (normalized.contains("don") && normalized.contains("allow"))
      || normalized.contains("不允许")
      || normalized.contains("拒绝")
    {
      return false
    }
    return normalized.contains("allow") || normalized.contains("允许")
  }
}
