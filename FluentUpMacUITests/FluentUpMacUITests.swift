import XCTest

final class FluentUpMacUITests: XCTestCase {
    @MainActor
    func testHomePlanAndInsightsInMacWindow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.launch()
        click(app.buttons["Skip setup"])
        let page = app.scrollViews["fluent-page"]
        XCTAssertTrue(page.waitForExistence(timeout: 6))
        let wheel = page.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.6))
        let insights = app.buttons["home-insights"]
        for _ in 0..<8 where !insights.isHittable {
            wheel.scroll(byDeltaX: 0, deltaY: -580)
        }
        click(insights)
        XCTAssertTrue(app.staticTexts["All-time progress"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["insights-achievements"].exists)
    }

    @MainActor
    func testStudioEndsEditingWithoutDiscardingReply() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.launch()
        click(app.buttons["Skip setup"])
        select("speak", in: app)
        click(app.buttons["open-conversation-studio"])
        click(app.buttons["studio-scenario-food"])
        let draft = app.textFields["studio-draft"]
        click(draft)
        draft.typeText("Could I have the soup?")
        click(app.buttons["Done editing"])
        XCTAssertEqual(draft.value as? String, "Could I have the soup?")
        XCTAssertTrue(app.buttons["Record voice"].isHittable)
        click(app.buttons["Submit response"])
        XCTAssertTrue(app.buttons["To go, please."].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Submit response"].isEnabled)
    }

    @MainActor
    func testSidebarScrollAndLessonProgressSurviveRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.launch()

        click(app.buttons["Get started"])
        click(app.buttons["Start learning"])
        let sidebar = app.outlines.firstMatch
        XCTAssertTrue(sidebar.waitForExistence(timeout: 8))

        select("learn", in: app)
        let page = app.scrollViews["fluent-page"]
        XCTAssertTrue(page.waitForExistence(timeout: 5))
        let firstLesson = app.buttons["lesson-en-greetings"]
        XCTAssertTrue(firstLesson.isHittable)
        let startingY = firstLesson.frame.minY
        let lastLesson = page.descendants(matching: .any)["lesson-en-skill-everyday-catchup"]
        XCTAssertFalse(lastLesson.exists && lastLesson.isHittable)

        let wheel = page.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.6))
        wheel.scroll(byDeltaX: 0, deltaY: -220)
        XCTAssertTrue(firstLesson.exists)
        XCTAssertLessThan(firstLesson.frame.minY, startingY - 30)
        for _ in 0..<22 {
            if lastLesson.exists && lastLesson.isHittable && page.frame.contains(lastLesson.frame) { break }
            wheel.scroll(byDeltaX: 0, deltaY: -760)
        }
        XCTAssertTrue(lastLesson.isHittable, page.debugDescription)
        XCTAssertTrue(page.frame.contains(lastLesson.frame))

        select("speak", in: app)
        click(app.buttons["Start a conversation"])
        XCTAssertTrue(app.staticTexts["Scripted practice"].waitForExistence(timeout: 5))
        select("practice", in: app)
        XCTAssertTrue(app.staticTexts["Practice"].waitForExistence(timeout: 5))
        select("profile", in: app)
        XCTAssertTrue(app.staticTexts["Guest learner"].waitForExistence(timeout: 5))
        select("home", in: app)

        click(app.buttons["home-continue"])
        click(app.buttons["Good morning"])
        click(app.buttons["Check answer"])
        click(app.buttons["Next question"])
        let answer = app.textFields["Your answer"]
        click(answer)
        answer.typeText("is")
        click(app.buttons["Check answer"])
        click(app.buttons["Next question"])
        click(app.buttons["Nice to meet you"])
        click(app.buttons["Check answer"])
        click(app.buttons["Finish lesson"])
        let award = app.staticTexts["lesson-xp-award"]
        XCTAssertTrue(award.waitForExistence(timeout: 5))
        XCTAssertTrue(displayText(award).contains("30"), award.debugDescription)
        click(app.buttons["Done"])
        assertProgress(in: app)

        app.terminate()
        app.launch()
        assertProgress(in: app)
    }

    @MainActor
    private func select(_ destination: String, in app: XCUIApplication) {
        click(app.descendants(matching: .any).matching(identifier: "destination-\(destination)").firstMatch)
    }

    @MainActor
    private func click(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 6))
        element.click()
    }

    @MainActor
    private func displayText(_ element: XCUIElement) -> String {
        [element.label, element.value as? String ?? ""].joined(separator: " ")
    }

    @MainActor
    private func assertProgress(in app: XCUIApplication) {
        let xp = app.descendants(matching: .any).matching(identifier: "home-xp").firstMatch
        let lessons = app.descendants(matching: .any).matching(identifier: "home-lessons").firstMatch
        XCTAssertTrue(xp.waitForExistence(timeout: 5))
        XCTAssertTrue(displayText(xp).contains("30"), xp.debugDescription)
        XCTAssertTrue(displayText(lessons).contains("1"), lessons.debugDescription)
    }
}
