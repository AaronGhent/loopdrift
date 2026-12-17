import XCTest

class RunnerUITests: XCTestCase {
  func testFolderPickerAndBookmark() {
    let app = XCUIApplication(bundleIdentifier: "nz.aghent.loopdrift")
    app.launch()
    sleep(2)
    if app.buttons["Dismiss"].exists {
      app.buttons["Dismiss"].tap()
    }
    app.staticTexts["Local and USB"].tap()
    sleep(2)
    let add = app.buttons["Add folder"].firstMatch
    XCTAssertTrue(add.waitForExistence(timeout: 5))
    add.tap()
    sleep(5)
    let onMyIPad = app.staticTexts["On My iPad"].firstMatch
    XCTAssertTrue(onMyIPad.waitForExistence(timeout: 5))
    onMyIPad.tap()
    sleep(3)
    let loopdriftFolder = app.staticTexts["Loopdrift"].firstMatch
    XCTAssertTrue(loopdriftFolder.waitForExistence(timeout: 5))
    loopdriftFolder.tap()
    sleep(2)
    let open = app.buttons["Open"].firstMatch
    XCTAssertTrue(open.waitForExistence(timeout: 5))
    XCTAssertTrue(open.isEnabled)
    open.tap()
    sleep(5)
    XCTAssertTrue(app.buttons["Play all"].firstMatch.waitForExistence(timeout: 10))
    print("PICK_OK")
    app.terminate()
    sleep(1)
    app.launch()
    sleep(3)
    if app.buttons["Dismiss"].exists {
      app.buttons["Dismiss"].tap()
    }
    app.staticTexts["Local and USB"].tap()
    sleep(3)
    let playAll = app.buttons["Play all"].firstMatch
    XCTAssertTrue(playAll.waitForExistence(timeout: 10))
    print("BOOKMARK_RESTART_OK")
    playAll.tap()
    sleep(3)
    print("PLAYER_TREE_BEGIN")
    print(app.debugDescription)
    print("PLAYER_TREE_END")
    XCTAssertTrue(app.staticTexts["LongShare.mp4"].firstMatch.waitForExistence(timeout: 10))
    print("PLAYBACK_SCREEN_OK")
  }
}
