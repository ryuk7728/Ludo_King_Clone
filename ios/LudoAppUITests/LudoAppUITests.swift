import XCTest

final class LudoAppUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testSaveExitAndColdResumeTwice() {
        let app = launch(rolls: "6")
        XCTAssertFalse(app.buttons["resume-match"].exists)
        startMatch(app)
        let die = app.buttons["roll-die"]
        let token = app.buttons["board-token-0-2"]
        let resume = app.buttons["resume-match"]
        let save = app.buttons["save-game"]
        waitForEnabled(die)
        die.tap()
        waitForEnabled(token)
        app.buttons["game-menu"].tap()
        waitForEnabled(save)
        capture("saveMenu", app)
        save.tap()
        waitForEnabled(resume)
        XCTAssertTrue(app.staticTexts["saved-turn"].label.contains("Rolled 6"))
        capture("resumeLobby", app)
        app.terminate()
        app.launch()
        waitForEnabled(resume)
        resume.tap()
        waitForEnabled(token)
        XCTAssertFalse(die.isEnabled)
        capture("resumeChoice", app)
        token.tap()
        waitForValue("On start square", on: token)
        waitForEnabled(die)
        app.buttons["game-menu"].tap()
        waitForEnabled(save)
        save.tap()
        waitForEnabled(resume)
        app.terminate()
        app.launch()
        waitForEnabled(resume)
        resume.tap()
        waitForEnabled(die)
        waitForValue("On start square", on: token)
        XCTAssertEqual(app.buttons["board-token-0-0"].value as? String, "In yard")
        capture("resumeBonus", app)
        die.tap()
        waitForEnabled(app.buttons["board-token-0-0"])
    }

    func testClassicStartsAndMakesASelectedMove() {
        let app = launch(rolls: "6")
        startMatch(app)
        let token = app.buttons["board-token-0-0"]
        XCTAssertTrue(token.waitForExistence(timeout: 25))
        XCTAssertEqual(token.value as? String, "In yard")
        let tray = app.buttons["roll-die"]
        waitForEnabled(tray)
        XCTAssertGreaterThan(tray.frame.width, 110)
        tray.coordinate(withNormalizedOffset: CGVector(dx: 0.06, dy: 0.5)).tap()
        waitForEnabled(app.buttons["board-token-0-0"])
        app.buttons["board-token-0-0"].tap()
        waitForValue("On start square", on: token)
        waitForEnabled(app.buttons["roll-die"])
    }

    func testOneTokenOutStartsEveryActivePlayerAndRestoresPendingChoice() {
        let app = launch(rolls: "6")
        startMatch(app, oneTokenOut: true)
        XCTAssertEqual(app.buttons["board-token-0-0"].value as? String, "On start square")
        XCTAssertEqual(app.buttons["board-token-2-0"].value as? String, "On start square")
        XCTAssertEqual(app.buttons["board-token-0-1"].value as? String, "In yard")

        let tray = app.buttons["roll-die"]
        waitForEnabled(tray)
        XCTAssertGreaterThan(tray.frame.width, 110)
        tray.coordinate(withNormalizedOffset: CGVector(dx: 0.06, dy: 0.5)).tap()
        waitForEnabled(app.buttons["board-token-0-0"])
        XCUIDevice.shared.press(.home)
        app.activate()
        waitForEnabled(app.buttons["board-token-0-0"])
        app.terminate()
        app.launch()
        app.buttons["resume-match"].tap()
        waitForEnabled(app.buttons["board-token-0-0"])
        app.buttons["board-token-0-1"].tap()
        waitForValue("On start square", on: app.buttons["board-token-0-1"])
        waitForEnabled(app.buttons["roll-die"])
    }

    func testBoardLayoutKeepsSquareMovesWholeStageAndPersists() {
        let app = launch(rolls: "6")
        startMatch(app)
        let board = app.descendants(matching: .any).matching(identifier: "ludo-board").firstMatch
        let die = app.buttons["roll-die"]
        XCTAssertTrue(board.waitForExistence(timeout: 25))
        let original = board.frame
        let originalDie = die.frame

        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        let vertical = app.sliders["vertical-position"]
        XCTAssertTrue(vertical.waitForExistence(timeout: 25))
        vertical.adjust(toNormalizedSliderPosition: 0.05)
        app.sliders["side-padding"].adjust(toNormalizedSliderPosition: 0.95)
        app.buttons["close-board-layout"].tap()

        capture("adjusted", app)
        let adjusted = board.frame
        XCTAssertEqual(adjusted.width, adjusted.height, accuracy: 1)
        XCTAssertLessThan(adjusted.width, original.width)
        XCTAssertEqual(adjusted.midX, original.midX, accuracy: 1)
        XCTAssertLessThan(adjusted.midY, original.midY)
        XCTAssertLessThan(die.frame.midY, originalDie.midY)
        waitForEnabled(die)
        die.tap()
        waitForEnabled(app.buttons["board-token-0-0"])
        let token = app.buttons["board-token-0-0"]
        token.tap()
        waitForValue("On start square", on: token)

        app.terminate()
        app.launch()
        app.buttons["resume-match"].tap()
        XCTAssertTrue(board.waitForExistence(timeout: 25))
        XCTAssertEqual(board.frame.midY, adjusted.midY, accuracy: 1)
        XCTAssertEqual(board.frame.width, adjusted.width, accuracy: 1)
        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        app.buttons["reset-board-layout"].tap()
        app.buttons["close-board-layout"].tap()
        XCTAssertEqual(board.frame.width, original.width, accuracy: 1)
        XCTAssertEqual(board.frame.midY, original.midY, accuracy: 1)
    }

    func testMotionSettingsPersistAndReset() {
        let app = launch(rolls: "6")
        startMatch(app)
        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        let speed = app.sliders["token-speed"]
        let ring = app.sliders["ring-speed"]
        XCTAssertTrue(speed.waitForExistence(timeout: 20))
        app.buttons["Slide"].tap()
        app.buttons["token-speed-minus"].tap()
        app.buttons["ring-speed-plus"].tap()
        XCTAssertTrue(app.staticTexts["token-speed-value"].label == "0.99×")
        XCTAssertTrue(app.staticTexts["ring-speed-value"].label == "1.01×")
        app.buttons["close-board-layout"].tap()
        app.terminate()
        app.launch()
        app.buttons["resume-match"].tap()
        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        XCTAssertTrue(speed.waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Slide"].isSelected)
        XCTAssertTrue(app.staticTexts["token-speed-value"].label == "0.99×")
        XCTAssertTrue(app.staticTexts["ring-speed-value"].label == "1.01×")
        speed.adjust(toNormalizedSliderPosition: 0.88)
        ring.adjust(toNormalizedSliderPosition: 0.08)
        XCTAssertFalse(app.staticTexts["token-speed-value"].label == "0.99×")
        XCTAssertFalse(app.staticTexts["ring-speed-value"].label == "1.01×")
        app.buttons["reset-board-layout"].tap()
        XCTAssertTrue(app.buttons["Hop"].isSelected)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "1.00×")).count, 2)
    }

    func testResultAndReplay() {
        let app = launch(rolls: "1", nearFinish: true)
        let die = app.buttons["roll-die"]
        XCTAssertTrue(die.waitForExistence(timeout: 25))
        waitForEnabled(die)
        die.tap()
        XCTAssertTrue(app.images["match-results"].waitForExistence(timeout: 25))
        capture("results", app)
        app.buttons["Play again"].tap()
        XCTAssertTrue(die.waitForExistence(timeout: 25))
        XCTAssertEqual(app.buttons["board-token-3-0"].value as? String, "In yard")
    }

    func testFourPlayerSetupShowsEveryStartingToken() {
        let app = launch(rolls: "3")
        app.buttons["new-match"].tap()
        app.buttons["setup-next"].tap()
        app.buttons["4"].tap()
        app.buttons["1 Token Out"].tap()
        XCTAssertTrue(app.buttons["roll-die"].waitForExistence(timeout: 25))
        capture("four", app)
        for seat in 0..<4 {
            XCTAssertEqual(app.buttons["board-token-\(seat)-0"].value as? String, "On start square")
            XCTAssertEqual(app.buttons["board-token-\(seat)-1"].value as? String, "In yard")
        }
    }

    func testComputerOpponent() {
        let app = launch(rolls: "1,2")
        app.buttons["computer-match"].tap()
        XCTAssertTrue(app.staticTexts["Computer"].waitForExistence(timeout: 15))
        app.buttons["setup-next"].tap()
        app.buttons["start-match"].tap()
        waitForEnabled(app.buttons["roll-die"])
        XCTAssertTrue(app.staticTexts["Computer"].exists)
    }

    func testQuickBot() {
        let app = launch(rolls: "1,2")
        app.buttons["new-match"].tap()
        app.buttons["Quick"].tap()
        app.buttons["setup-next"].tap()
        app.buttons["3"].tap()
        app.buttons["bot-1"].tap()
        app.buttons["start-match"].tap()
        let die = app.buttons["roll-die"]
        XCTAssertTrue(die.waitForExistence(timeout: 25))
        XCTAssertEqual(app.buttons["board-token-3-1"].value as? String, "On start square")
        waitForEnabled(die)
        die.tap()
        waitForValue("On the board", on: app.buttons["board-token-3-0"])
        waitForValue("On the board", on: app.buttons["board-token-0-0"])
    }

    func testGuestToFirstTurn() {
        let app = XCUIApplication()
        app.launchArguments = ["--test-session=\(UUID().uuidString)", "--guest-setup", "--rolls=6"]
        app.launch()
        capture("guest", app)
        app.buttons["guest"].tap()
        capture("profile", app)
        app.buttons["Avatar 3"].tap()
        app.buttons["save-profile"].tap()
        capture("home", app)
        XCTAssertTrue(app.staticTexts["Ludo"].exists)
        app.buttons["settings"].tap()
        capture("settings", app)
        let sound = app.buttons["toggle-sound"]
        XCTAssertEqual(sound.value as? String, "Off")
        sound.tap()
        XCTAssertEqual(sound.value as? String, "On")
        app.buttons["back"].tap()
        app.buttons["new-match"].tap()
        capture("select", app)
        app.buttons["setup-next"].tap()
        capture("setup", app)
        app.buttons["start-match"].tap()
        let tray = app.buttons["roll-die"]
        waitForEnabled(tray)
        capture("board", app)
        let board = app.descendants(matching: .any).matching(identifier: "ludo-board").firstMatch
        XCTAssertEqual(board.frame.minX, app.frame.maxX - board.frame.maxX, accuracy: 1)
        XCTAssertGreaterThanOrEqual(board.frame.minX, 4)
        XCTAssertLessThanOrEqual(board.frame.maxY, tray.frame.minY)
        XCTAssertTrue(app.frame.contains(tray.frame))
        XCTAssertEqual(tray.frame.width, 127, accuracy: 1)
        XCTAssertEqual(tray.frame.height, 90, accuracy: 1)
        // Tap the inactive tray mirrored through the board center.
        app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: 2 * board.frame.midX - tray.frame.midX, dy: 2 * board.frame.midY - tray.frame.midY)
        ).tap()
        XCTAssertTrue(tray.isEnabled)
        tray.coordinate(withNormalizedOffset: CGVector(dx: 0.80, dy: 0.94)).tap()
        waitForEnabled(app.buttons["board-token-3-0"])
        for slot in 0..<4 {
            XCTAssertTrue(app.buttons["board-token-3-\(slot)"].isEnabled)
            XCTAssertFalse(app.buttons["board-token-1-\(slot)"].isEnabled)
        }
        XCTAssertFalse(tray.isEnabled)
        capture("six", app)
    }

    private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitForEnabled(_ item: XCUIElement) {
        let state = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND enabled == true"), object: item)
        XCTAssertEqual(XCTWaiter.wait(for: [state], timeout: 30), .completed)
    }

    func testNeighboringChoicesAndPair() {
        for stacked in [false, true] {
            let app = XCUIApplication()
            app.launchArguments = ["--test-session=\(UUID().uuidString)", "--neighbors", "--rolls=2"]
            if stacked { app.launchArguments.append("--pair") }
            app.launch()
            let die = app.buttons["roll-die"]
            waitForEnabled(die)
            if stacked { capture("pair", app) }
            die.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
            let upper = app.buttons["board-token-1-1"]
            let lower = app.buttons["board-token-1-0"]
            waitForEnabled(upper)
            waitForEnabled(lower)
            capture(stacked ? "pairSelected" : "neighbors", app)
            // Tap the center of the first member of the upper pair, despite the overlap.
            upper.tap()
            waitForEnabled(die)
            XCTAssertEqual(upper.value as? String, "On the board")
            if stacked { XCTAssertEqual(app.buttons["board-token-1-2"].value as? String, "On start square") }
            app.terminate()
        }
    }

    func testCrowdedTouchAndReachPreference() {
        let app = XCUIApplication()
        app.launchArguments = ["--test-session=\(UUID().uuidString)", "--crowd", "--rolls=2"]
        app.launch()
        let die = app.buttons["roll-die"]
        waitForEnabled(die)
        let initial = die.frame
        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        let slider = app.sliders["dice-reach"]
        XCTAssertTrue(slider.waitForExistence(timeout: 30))
        slider.adjust(toNormalizedSliderPosition: 0.95)
        capture("diceSetting", app)
        app.buttons["close-board-layout"].tap()
        waitForEnabled(die)
        XCTAssertGreaterThan(die.frame.height, initial.height + 10)
        XCTAssertEqual(die.frame.minY, initial.minY, accuracy: 1)
        let expanded = die.frame.height
        app.terminate()
        app.launch()
        app.buttons["resume-match"].tap()
        waitForEnabled(die)
        XCTAssertEqual(die.frame.height, expanded, accuracy: 1)
        die.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap()
        let left = app.buttons["board-token-3-0"]
        waitForEnabled(left)
        let original = left.frame.midY
        capture("crowd", app)
        left.tap()
        waitForEnabled(die)
        XCTAssertGreaterThan(left.frame.midY - original, 30)
        capture("crowdAfter", app)
        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        app.buttons["reset-board-layout"].tap()
        app.buttons["close-board-layout"].tap()
        waitForEnabled(die)
        XCTAssertEqual(die.frame.height, initial.height, accuracy: 1)
    }

    func testSharedPinCanCaptureAndLeaveGreenVisible() {
        let app = launch(rolls: "3,5", shared: true)
        let die = app.buttons["roll-die"]
        waitForEnabled(die)
        capture("stacks", app)
        die.tap()
        let blue = app.buttons["board-token-3-0"]
        let green = app.buttons["board-token-1-0"]
        waitForEnabled(blue)
        XCTAssertFalse(green.isEnabled)
        capture("shared", app)
        blue.tap()
        waitForValue("In yard", on: app.buttons["board-token-0-0"])
        waitForEnabled(die)
        XCTAssertEqual(green.value as? String, "On the board")
        capture("returned", app)
        die.tap()
        waitForEnabled(blue)
        blue.tap()
        waitForEnabled(die)
        XCTAssertEqual(blue.value as? String, "On the board")
    }

    func testGameplayVideo() {
        let app = launch(rolls: "6,4,3,5,1,1,1,1,1,1", recording: true)
        XCTAssertTrue(app.images["match-results"].waitForExistence(timeout: 100))
        Thread.sleep(forTimeInterval: 4)
    }

    private func launch(rolls: String, nearFinish: Bool = false, recording: Bool = false, shared: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--test-session=\(UUID().uuidString)", "--rolls=\(rolls)"]
        if recording { app.launchArguments.append("--record-demo-audio") }
        if shared { app.launchArguments.append("--shared-test") }
        if nearFinish { app.launchArguments.append("--near-finish") }
        app.launch()
        return app
    }

    private func waitForValue(_ value: String, on element: XCUIElement) {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", value), object: element
        )
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 20), .completed)
    }

    private func startMatch(_ app: XCUIApplication, oneTokenOut: Bool = false) {
        app.buttons["new-match"].tap()
        app.buttons["setup-next"].tap()
        app.buttons["Red"].tap()
        app.buttons[oneTokenOut ? "1 Token Out" : "start-match"].tap()
        XCTAssertTrue(app.buttons["roll-die"].waitForExistence(timeout: 25))
    }
}
