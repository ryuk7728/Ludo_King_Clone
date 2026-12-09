import XCTest

final class LudoAppUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testClassicStartsAndMakesASelectedMove() {
        let app = launch(rolls: "6")
        startMatch(app)
        let token = app.buttons["board-token-0-0"]
        XCTAssertTrue(token.waitForExistence(timeout: 5))
        XCTAssertEqual(token.value as? String, "In yard")
        app.buttons["roll-die"].tap()
        XCTAssertTrue(app.staticTexts["choose-token"].waitForExistence(timeout: 5))
        app.buttons["board-token-0-0"].tap()
        waitForValue("On start square", on: token)
        XCTAssertTrue(app.buttons["roll-die"].isEnabled)
    }

    func testOneTokenOutStartsEveryActivePlayerAndRestoresPendingChoice() {
        let app = launch(rolls: "6")
        startMatch(app, oneTokenOut: true)
        XCTAssertEqual(app.buttons["board-token-0-0"].value as? String, "On start square")
        XCTAssertEqual(app.buttons["board-token-2-0"].value as? String, "On start square")
        XCTAssertEqual(app.buttons["board-token-0-1"].value as? String, "In yard")

        app.buttons["roll-die"].tap()
        XCTAssertTrue(app.staticTexts["choose-token"].waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.staticTexts["choose-token"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        app.buttons["resume-match"].tap()
        XCTAssertTrue(app.staticTexts["choose-token"].waitForExistence(timeout: 5))
        app.buttons["board-token-0-1"].tap()
        waitForValue("On start square", on: app.buttons["board-token-0-1"])
        XCTAssertTrue(app.buttons["roll-die"].isEnabled)
    }

    func testBoardLayoutKeepsSquareMovesWholeStageAndPersists() {
        let app = launch(rolls: "6")
        startMatch(app)
        let board = app.descendants(matching: .any).matching(identifier: "ludo-board").firstMatch
        let die = app.buttons["roll-die"]
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        let original = board.frame
        let originalDie = die.frame

        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        let vertical = app.sliders["vertical-position"]
        XCTAssertTrue(vertical.waitForExistence(timeout: 5))
        vertical.adjust(toNormalizedSliderPosition: 0.05)
        app.sliders["side-padding"].adjust(toNormalizedSliderPosition: 0.95)
        app.buttons["close-board-layout"].tap()

        let adjusted = board.frame
        XCTAssertEqual(adjusted.width, adjusted.height, accuracy: 1)
        XCTAssertLessThan(adjusted.width, original.width)
        XCTAssertEqual(adjusted.midX, original.midX, accuracy: 1)
        XCTAssertLessThan(adjusted.midY, original.midY)
        XCTAssertLessThan(die.frame.midY, originalDie.midY)
        die.tap()
        XCTAssertTrue(app.staticTexts["choose-token"].waitForExistence(timeout: 5))
        let token = app.buttons["board-token-0-0"]
        token.tap()
        waitForValue("On start square", on: token)

        app.terminate()
        app.launch()
        app.buttons["resume-match"].tap()
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        XCTAssertEqual(board.frame.midY, adjusted.midY, accuracy: 1)
        XCTAssertEqual(board.frame.width, adjusted.width, accuracy: 1)
        app.buttons["game-menu"].tap()
        app.buttons["board-layout"].tap()
        app.buttons["reset-board-layout"].tap()
        app.buttons["close-board-layout"].tap()
        XCTAssertEqual(board.frame.width, original.width, accuracy: 1)
        XCTAssertEqual(board.frame.midY, original.midY, accuracy: 1)
    }

    func testResultAndReplay() {
        let app = launch(rolls: "1", nearFinish: true)
        let die = app.buttons["roll-die"]
        XCTAssertTrue(die.waitForExistence(timeout: 5))
        die.tap()
        XCTAssertTrue(app.staticTexts["match-results"].waitForExistence(timeout: 5))
        app.buttons["Play again"].tap()
        XCTAssertTrue(die.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["board-token-0-0"].value as? String, "In yard")
    }

    func testFourPlayerSetupShowsEveryStartingToken() {
        let app = launch(rolls: "3")
        app.buttons["new-match"].tap()
        app.buttons["4"].tap()
        app.buttons["1 Token Out"].tap()
        app.buttons["start-match"].tap()
        XCTAssertTrue(app.buttons["roll-die"].waitForExistence(timeout: 5))
        for seat in 0..<4 {
            XCTAssertEqual(app.buttons["board-token-\(seat)-0"].value as? String, "On start square")
            XCTAssertEqual(app.buttons["board-token-\(seat)-1"].value as? String, "In yard")
        }
    }

    func testQuickWithBlueStartsTwoTokensAndComputerTakesItsTurn() {
        let app = launch(rolls: "1,2")
        app.buttons["computer-match"].tap()
        XCTAssertTrue(app.staticTexts["Computer"].waitForExistence(timeout: 15))
        app.buttons["Quick"].tap()
        app.buttons["Blue"].tap()
        app.buttons["start-match"].tap()
        let die = app.buttons["roll-die"]
        XCTAssertTrue(die.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["board-token-3-1"].value as? String, "On start square")
        die.tap()
        waitForValue("On the board", on: app.buttons["board-token-3-0"])
        waitForValue("On the board", on: app.buttons["board-token-1-0"])
    }

    func testGameplayVideo() {
        let app = launch(rolls: "6,4", recording: true)
        app.buttons["new-match"].tap()
        app.buttons["start-match"].tap()
        XCTAssertTrue(app.buttons["roll-die"].waitForExistence(timeout: 5))
        let die = app.buttons["roll-die"]
        let token = app.buttons["board-token-3-0"]

        markVideo("normal-start")
        Thread.sleep(forTimeInterval: 0.7)
        die.tap()
        XCTAssertTrue(app.staticTexts["choose-token"].waitForExistence(timeout: 5))
        token.tap()
        waitForValue("On start square", on: token)
        die.tap()
        waitForValue("Player 2", on: die)
        Thread.sleep(forTimeInterval: 1.2)
        markVideo("normal-end")

        app.terminate()
        let finalTurn = launch(rolls: "1", nearFinish: true, recording: true)
        let finalDie = finalTurn.buttons["roll-die"]
        XCTAssertTrue(finalDie.waitForExistence(timeout: 5))
        markVideo("win-start")
        Thread.sleep(forTimeInterval: 0.8)
        finalDie.tap()
        XCTAssertTrue(finalTurn.staticTexts["match-results"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 2.8)
        markVideo("win-end")
    }

    private func launch(rolls: String, nearFinish: Bool = false, recording: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--test-session=\(UUID().uuidString)", "--rolls=\(rolls)"]
        if recording { app.launchArguments.append("--record-demo-audio") }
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

    private func markVideo(_ type: String) {
        print("LUDO_VIDEO \(type) \(Date().timeIntervalSince1970)")
    }

    private func startMatch(_ app: XCUIApplication, oneTokenOut: Bool = false) {
        app.buttons["new-match"].tap()
        app.buttons["Red"].tap()
        if oneTokenOut { app.buttons["1 Token Out"].tap() }
        app.buttons["start-match"].tap()
        XCTAssertTrue(app.buttons["roll-die"].waitForExistence(timeout: 5))
    }
}
