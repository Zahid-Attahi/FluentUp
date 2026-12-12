import XCTest

final class FluentUpUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testBetaLearnerJourneyKeepsProgressSeparatedAfterRelaunch() {
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["Get started"].waitForExistence(timeout: 6))
        app.buttons["Get started"].tap()
        let level = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Current proficiency")).firstMatch
        reveal(level, in: app)
        level.tap()
        app.buttons["A2"].tap()
        reveal(app.buttons["Start learning"], in: app)
        app.buttons["Start learning"].tap()
        XCTAssertTrue(app.buttons["home-language"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["home-language"].label.contains("English · A2"))

        app.buttons["home-continue"].tap()
        let check = app.buttons["Check answer"]
        let next = app.buttons["Next question"]
        let morning = app.buttons["Good morning"]
        reveal(morning, in: app)
        morning.tap()
        reveal(check, in: app)
        check.tap()
        reveal(next, in: app)
        next.tap()
        let answer = app.textFields["Your answer"]
        answer.tap()
        answer.typeText("is")
        reveal(check, in: app)
        check.tap()
        reveal(next, in: app)
        next.tap()
        app.buttons["Nice to meet you"].tap()
        reveal(check, in: app)
        check.tap()
        reveal(app.buttons["Finish lesson"], in: app)
        app.buttons["Finish lesson"].tap()
        XCTAssertTrue(app.staticTexts["lesson-xp-award"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["lesson-xp-award"].label.contains("30"))
        app.buttons["Done"].tap()
        assertCompleted("1", in: app)

        app.tabBars.buttons["Learn"].tap()
        let unlocked = app.buttons["lesson-en-unit-greetings-phrases"]
        reveal(unlocked, in: app)
        XCTAssertTrue(unlocked.isEnabled)
        let missions = app.buttons["open-missions"]
        reveal(missions, in: app, up: false)
        missions.tap()
        reachBottomControl(app.buttons["mission-coffee"], in: app)
        app.buttons["mission-coffee"].tap()
        reachBottomControl(app.buttons["Begin mission"], in: app)
        app.buttons["Begin mission"].tap()
        let advance = app.buttons["Continue"]
        for option in ["route-0", "continue", "continue"] {
            let choice = app.buttons["mission-option-\(option)"]
            reachBottomControl(choice, in: app)
            choice.tap()
            reachBottomControl(advance, in: app)
            advance.tap()
        }
        XCTAssertTrue(app.staticTexts["Mission complete"].waitForExistence(timeout: 5))

        openCoach(in: app)
        XCTAssertTrue(app.buttons["Record voice"].exists)
        back(in: app)
        let shadowing = app.buttons["speak-shadowing"]
        reveal(shadowing, in: app, up: false)
        shadowing.tap()
        let firstPrompt = app.buttons["shadowing/english/introduction"]
        reachBottomControl(firstPrompt, in: app)
        firstPrompt.tap()
        XCTAssertTrue(app.staticTexts["speaking-target"].waitForExistence(timeout: 5))
        back(in: app)
        back(in: app)
        let studio = app.buttons["open-conversation-studio"]
        reveal(studio, in: app, up: false)
        studio.tap()
        let food = app.buttons["studio-scenario-food"]
        reachBottomControl(food, in: app)
        food.tap()
        let draft = app.descendants(matching: .any).matching(identifier: "studio-draft").firstMatch
        for reply in ["Could I have the soup?", "To go, please."] {
            XCTAssertTrue(draft.waitForExistence(timeout: 5))
            draft.tap()
            draft.typeText(reply)
            app.buttons["Submit response"].tap()
        }
        XCTAssertTrue(app.staticTexts["Conversation complete"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Home"].tap()
        let review = app.buttons["daily-plan-vocabulary"]
        reachBottomControl(review, in: app)
        review.tap()
        app.buttons["Show translation"].tap()
        app.buttons["Remembered"].tap()
        back(in: app)

        let daily = app.descendants(matching: .any).matching(identifier: "daily-challenge-lesson").firstMatch
        reachBottomControl(daily, in: app)
        XCTAssertTrue(daily.label.contains("1 of 1 complete"))
        let insights = app.buttons["home-insights"]
        reachBottomControl(insights, in: app)
        insights.tap()
        app.buttons["insights-achievements"].tap()
        let firstLesson = app.descendants(matching: .any).matching(identifier: "achievement-firstLesson").firstMatch
        XCTAssertTrue(firstLesson.waitForExistence(timeout: 5))
        XCTAssertTrue(firstLesson.label.contains("Unlocked"))
        back(in: app)
        XCTAssertTrue(app.navigationBars["Learning Insights"].exists)

        app.terminate()
        launchGuest(app)
        assertCompleted("1", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["home-xp"].label.contains("70"))
        switchCourse("Spanish", in: app)
        assertCompleted("0", in: app)
        switchCourse("English", in: app)
        assertCompleted("1", in: app)
    }

    @MainActor
    func testDailyPlanUpdatesChallengeAndShowsAchievementsAndInsights() {
        let app = XCUIApplication()
        launchGuest(app)
        let vocabulary = app.buttons["daily-plan-vocabulary"]
        reachBottomControl(vocabulary, in: app)
        vocabulary.tap()
        XCTAssertTrue(app.buttons["Show translation"].waitForExistence(timeout: 5))
        app.buttons["Show translation"].tap()
        app.buttons["Remembered"].tap()
        back(in: app)

        let verifiedReview = app.descendants(matching: .any).matching(identifier: "daily-challenge-vocabulary").firstMatch
        reachBottomControl(verifiedReview, in: app)
        XCTAssertTrue(verifiedReview.label.contains("1 of 5 complete"), verifiedReview.label)

        app.terminate()
        launchGuest(app)
        reachBottomControl(verifiedReview, in: app)
        XCTAssertTrue(verifiedReview.label.contains("1 of 5 complete"), verifiedReview.label)

        let insights = app.buttons["home-insights"]
        reachBottomControl(insights, in: app)
        insights.tap()
        XCTAssertTrue(app.navigationBars["Learning Insights"].waitForExistence(timeout: 5))
        let weekly = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Weekly learning review")).firstMatch
        XCTAssertTrue(weekly.waitForExistence(timeout: 5))
        weekly.tap()
        XCTAssertTrue(app.staticTexts["Last seven days"].waitForExistence(timeout: 5))
        reveal(app.staticTexts["Suggested next focus"], in: app)
        back(in: app)
        let achievements = app.buttons["insights-achievements"]
        XCTAssertTrue(achievements.waitForExistence(timeout: 5))
        XCTAssertTrue(achievements.isHittable)
        achievements.tap()
        let first = app.descendants(matching: .any).matching(identifier: "achievement-firstLesson").firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertTrue(first.label.contains("Locked"), first.label)
        capturePortfolioScreen("Portfolio Achievements", in: app)
    }

    @MainActor
    func testHomeDestinationsLanguageAndSavedLesson() {
        let app = XCUIApplication()
        launchGuest(app)
        switchCourse("English", in: app)
        app.tabBars.buttons["Learn"].tap()
        reachBottomControl(app.buttons["lesson-en-greetings"], in: app)
        app.buttons["lesson-en-greetings"].tap()
        XCTAssertTrue(app.staticTexts["Question 1 of 3"].waitForExistence(timeout: 5))
        let feedback = app.descendants(matching: .any).matching(identifier: "lesson-feedback").firstMatch
        if !feedback.exists {
            let choice = app.buttons["Good morning"]
            reachBottomControl(choice, in: app)
            choice.tap()
            let check = app.buttons["Check answer"]
            XCTAssertTrue(check.isEnabled)
            reachBottomControl(check, in: app)
            check.tap()
        }
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertTrue(feedback.label.contains("Correct"), feedback.label)

        app.terminate()
        launchGuest(app)
        reveal(app.buttons["home-resume"], in: app)
        app.buttons["home-resume"].tap()
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertTrue(feedback.label.contains("Correct"), feedback.label)
        reveal(app.buttons["Next question"], in: app)
        app.buttons["Next question"].tap()
        let answer = app.textFields["Your answer"]
        answer.tap()
        answer.typeText("is")
        reveal(app.buttons["Check answer"], in: app)
        app.buttons["Check answer"].tap()
        let nextQuestionButton = app.buttons["Next question"]
        reachBottomControl(nextQuestionButton, in: app)
        nextQuestionButton.tap()
        let lastChoice = app.buttons["Nice to meet you"]
        reveal(lastChoice, in: app)
        lastChoice.tap()
        app.buttons["Check answer"].tap()
        reveal(app.buttons["Finish lesson"], in: app)
        app.buttons["Finish lesson"].tap()
        XCTAssertTrue(app.staticTexts["Lesson complete"].exists)
        let award = app.staticTexts["lesson-xp-award"]
        XCTAssertTrue(award.waitForExistence(timeout: 4))
        XCTAssertTrue(award.label.contains("30"), award.label)
        app.buttons["Done"].tap()

        let xp = app.descendants(matching: .any)["home-xp"]
        XCTAssertTrue(xp.waitForExistence(timeout: 5))
        let savedXP = xp.label
        app.terminate()
        launchGuest(app)
        XCTAssertTrue(xp.waitForExistence(timeout: 5))
        XCTAssertEqual(xp.label, savedXP)
        assertCompleted("1", in: app)
        switchCourse("Spanish", in: app)
        assertCompleted("0", in: app)
        switchCourse("English", in: app)
        assertCompleted("1", in: app)
        app.tabBars.buttons["Learn"].tap()
        let unlocked = app.buttons["lesson-en-unit-greetings-phrases"]
        reveal(unlocked, in: app)
        XCTAssertTrue(unlocked.isEnabled)
        app.tabBars.buttons["Home"].tap()
        app.swipeDown()

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "FluentUp Home"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        checkDestination("home-ai", title: "Conversation", in: app)
        checkDestination("home-coach", title: "Pronunciation Coach", in: app)
        checkDestination("home-listen", title: "Listening Practice", in: app)
        reveal(app.buttons["home-continue"], in: app, up: false)
        app.buttons["home-continue"].tap()
        XCTAssertTrue(app.staticTexts["Question 1 of 4"].exists)
        completeUnitFollowUp(in: app)
        // Capture the completion screen after the question-to-summary transition.
        RunLoop.current.run(until: Date().addingTimeInterval(0.55))
        let completion = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        completion.name = "Phase 6 Completion"
        completion.lifetime = .keepAlways
        add(completion)
        reveal(app.buttons["Done"], in: app)
        app.buttons["Done"].tap()
        assertCompleted("2", in: app)
        let unitXP = xp.label
        XCTAssertNotEqual(unitXP, savedXP)
        app.terminate()
        launchGuest(app)
        assertCompleted("2", in: app)
        XCTAssertEqual(xp.label, unitXP)
        let home = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        home.name = "Phase 6 Home"
        home.lifetime = .keepAlways
        add(home)
        app.tabBars.buttons["Learn"].tap()
        reveal(app.buttons["lesson-en-coffee"], in: app)
        XCTAssertTrue(app.buttons["lesson-en-coffee"].isEnabled)
        app.swipeDown()
        let learn = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        learn.name = "Phase 6 Learn"
        learn.lifetime = .keepAlways
        add(learn)
        app.tabBars.buttons["Home"].tap()
        reveal(app.buttons["Open profile"], in: app, up: false)
        app.buttons["Open profile"].tap()
        XCTAssertTrue(app.staticTexts["Guest learner"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func completeUnitFollowUp(in app: XCUIApplication) {
        let heard = app.buttons["Good afternoon, how are you?"]
        reveal(heard, in: app)
        heard.tap()
        respondAndAdvance(in: app)

        for word in ["My", "name", "is", "Elena"] {
            reveal(app.buttons[word], in: app)
            app.buttons[word].tap()
        }
        respondAndAdvance(in: app)

        for (source, translation) in [
            ("good afternoon", "buenas tardes"), ("goodbye", "adiós"), ("nice to meet you", "mucho gusto")
        ] {
            let match = app.buttons["match-\(source)"]
            reveal(match, in: app)
            match.tap()
            app.buttons[translation].tap()
        }
        respondAndAdvance(in: app)

        let nextQuestion = app.staticTexts["Question 4 of 4"]
        XCTAssertTrue(nextQuestion.waitForExistence(timeout: 5))
        XCTAssertTrue(nextQuestion.isHittable)
        let topInset = nextQuestion.frame.minY - app.navigationBars.firstMatch.frame.maxY
        XCTAssertGreaterThanOrEqual(topInset, -1)
        XCTAssertLessThan(topInset, 32, "The next exercise should start below the navigation bar.")
        let answer = app.textFields["Your answer"]
        reveal(answer, in: app)
        answer.tap()
        answer.typeText("good afternoon how are you")
        let check = app.buttons["Check answer"]
        reveal(check, in: app)
        check.tap()
        reveal(app.buttons["Finish lesson"], in: app)
        app.buttons["Finish lesson"].tap()
        XCTAssertTrue(app.staticTexts["lesson-xp-award"].label.contains("40"))
        XCTAssertTrue(app.staticTexts["Unit complete · Greetings and introductions"].exists)
    }

    @MainActor
    private func respondAndAdvance(in app: XCUIApplication) {
        let check = app.buttons["Check answer"]
        reveal(check, in: app)
        check.tap()
        let feedback = app.descendants(matching: .any).matching(identifier: "lesson-feedback").firstMatch
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertTrue(feedback.label.contains("Correct"), feedback.label)
        reveal(app.buttons["Next question"], in: app)
        app.buttons["Next question"].tap()
    }

    @MainActor
    func testFlashcardReviewPersistsAcrossLaunch() {
        let app = XCUIApplication()
        launchGuest(app)
        app.tabBars.buttons["Practice"].tap()
        let due = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "flashcards due")).firstMatch
        XCTAssertTrue(due.waitForExistence(timeout: 5))
        let before = due.label
        let flashcards = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Vocabulary flashcards")).firstMatch
        reachBottomControl(flashcards, in: app)
        flashcards.tap()
        XCTAssertTrue(app.navigationBars["Flashcards"].waitForExistence(timeout: 5))
        app.buttons["Show translation"].tap()
        app.buttons["Remembered"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Card 2 of")).firstMatch.exists)
        app.terminate()
        launchGuest(app)
        app.tabBars.buttons["Practice"].tap()
        XCTAssertTrue(due.waitForExistence(timeout: 5))
        XCTAssertNotEqual(due.label, before)
    }

    @MainActor
    func testMicrophoneDenialKeepsReferenceControls() {
        let app = XCUIApplication()
        app.terminate()
        app.resetAuthorizationStatus(for: .microphone)
        launchGuest(app)
        openCoach(in: app)
        reveal(app.buttons["Record voice"], in: app)
        app.buttons["Record voice"].tap()
        let deny = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Don’t Allow"]
        XCTAssertTrue(deny.waitForExistence(timeout: 8))
        deny.tap()
        XCTAssertTrue(app.buttons["Open Settings"].waitForExistence(timeout: 5))
        reveal(app.buttons["Play reference"], in: app)
        XCTAssertTrue(app.buttons["Play reference"].isEnabled)
    }

    @MainActor
    func testMissedQuestionCanBeRetriedAndLeavesTheDueQueue() {
        let app = XCUIApplication()
        launchGuest(app)
        switchCourse("English", in: app)
        app.tabBars.buttons["Learn"].tap()
        reveal(app.buttons["lesson-en-greetings"], in: app)
        app.buttons["lesson-en-greetings"].tap()

        let wrong = app.buttons["Good night"]
        reveal(wrong, in: app)
        wrong.tap()
        let check = app.buttons["Check answer"]
        reveal(check, in: app)
        check.tap()
        let inlineRetry = app.buttons["Try again"]
        reveal(inlineRetry, in: app)
        inlineRetry.tap()
        let correct = app.buttons["Good morning"]
        reveal(correct, in: app, up: false)
        correct.tap()
        reveal(check, in: app)
        check.tap()
        let feedback = app.descendants(matching: .any).matching(identifier: "lesson-feedback").firstMatch
        XCTAssertTrue(feedback.label.contains("Correct"))
        reveal(app.buttons["Next question"], in: app)
        app.buttons["Next question"].tap()
        let blank = app.textFields["Your answer"]
        blank.tap()
        blank.typeText("is")
        app.buttons["Check answer"].tap()
        reveal(app.buttons["Next question"], in: app)
        app.buttons["Next question"].tap()
        app.buttons["Nice to meet you"].tap()
        app.buttons["Check answer"].tap()
        reveal(app.buttons["Finish lesson"], in: app)
        app.buttons["Finish lesson"].tap()
        XCTAssertTrue(app.staticTexts["2 of 3 correct"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.tabBars.buttons["Practice"].tap()
        let retry = app.buttons["Retry missed questions"]
        reveal(retry, in: app)
        retry.tap()
        XCTAssertTrue(app.staticTexts["Question 1 of 1"].waitForExistence(timeout: 5))
        app.buttons["Good morning"].tap()
        app.buttons["Check answer"].tap()
        reveal(app.buttons["Finish lesson"], in: app)
        app.buttons["Finish lesson"].tap()
        XCTAssertTrue(app.staticTexts["1 of 1 correct"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["lesson-xp-award"].exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["No questions due"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testReferenceSpeechDoesNotNeedMicrophonePermission() throws {
        let app = XCUIApplication()
        launchGuest(app)
        let conversation = app.buttons["home-ai"]
        reachBottomControl(conversation, in: app)
        conversation.tap()
        XCTAssertTrue(app.navigationBars["Conversation"].waitForExistence(timeout: 5))

        let play = app.buttons["Play prompt"]
        reveal(play, in: app)
        play.tap()
        guard app.buttons["Stop prompt"].waitForExistence(timeout: 3) else {
            let voiceError = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "reference voice for this language is unavailable")).firstMatch
            if voiceError.exists { throw XCTSkip("Simulator has no reference voice installed for this locale.") }
            XCTFail("Reference speech did not enter its playback state.")
            return
        }
        XCTAssertTrue(play.waitForExistence(timeout: 12))
        openCoach(in: app)
        let slowReference = app.buttons["Play slowly"]
        reveal(slowReference, in: app)
        slowReference.tap()
        XCTAssertTrue(app.buttons["Stop slow reference"].waitForExistence(timeout: 3))
        XCTAssertTrue(slowReference.waitForExistence(timeout: 12))
        XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"].exists)
    }

    @MainActor
    func testConversationStudioCompletesTextDialogueAndRestoresHistory() {
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        launchGuest(app)
        app.tabBars.buttons["Speak"].tap()
        capturePortfolioScreen("Portfolio Speak", in: app)
        let studio = app.buttons["open-conversation-studio"]
        reachBottomControl(studio, in: app)
        studio.tap()
        let food = app.buttons["studio-scenario-food"]
        reachBottomControl(food, in: app)
        food.tap()

        let draft = app.descendants(matching: .any).matching(identifier: "studio-draft").firstMatch
        let submit = app.buttons["Submit response"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.tap()
        draft.typeText("Could I have the soup?")
        let hideKeyboard = app.buttons["Hide keyboard"]
        XCTAssertTrue(hideKeyboard.waitForExistence(timeout: 5))
        hideKeyboard.tap()
        XCTAssertTrue(app.buttons["Record voice"].isHittable)
        XCTAssertTrue(draft.value as? String == "Could I have the soup?")
        submit.tap()
        XCTAssertTrue(app.staticTexts["The soup today is tomato. I’ll put that in for you."].waitForExistence(timeout: 5))
        capturePortfolioScreen("Portfolio Conversation Studio", in: app)

        app.terminate()
        launchGuest(app)
        app.tabBars.buttons["Speak"].tap()
        reachBottomControl(studio, in: app)
        studio.tap()
        let resume = app.buttons["studio-resume"]
        reachBottomControl(resume, in: app)
        resume.tap()
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        draft.tap()
        draft.typeText("To go, please.")
        submit.tap()
        XCTAssertTrue(app.staticTexts["Conversation complete"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["I’ll put a lid on the soup and pack it for you."].exists)

        back(in: app)
        let history = app.buttons["studio-history"]
        reachBottomControl(history, in: app)
        history.tap()
        XCTAssertTrue(app.staticTexts["Beginner · Complete"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testShadowingStudioNavigatesScrollsAndHandlesDeniedMicrophone() {
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.resetAuthorizationStatus(for: .microphone)
        launchGuest(app)
        app.tabBars.buttons["Speak"].tap()
        let studio = app.buttons["speak-shadowing"]
        reachBottomControl(studio, in: app)
        studio.tap()

        let first = app.buttons["shadowing/english/introduction"]
        reachBottomControl(first, in: app)
        let last = app.buttons["shadowing/english/different-opinion"]
        XCTAssertFalse(isAboveTabBar(last, in: app))
        first.tap()
        let target = app.staticTexts["speaking-target"]
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        XCTAssertTrue(target.label.contains("new to this neighborhood"))
        let normal = app.buttons["Play reference"]
        reachBottomControl(normal, in: app)
        normal.tap()
        XCTAssertTrue(app.buttons["Stop reference"].waitForExistence(timeout: 3))
        XCTAssertTrue(normal.waitForExistence(timeout: 12))
        let slow = app.buttons["Play slowly"]
        reachBottomControl(slow, in: app)
        slow.tap()
        XCTAssertTrue(app.buttons["Stop slow reference"].waitForExistence(timeout: 3))
        XCTAssertTrue(slow.waitForExistence(timeout: 12))

        let record = app.buttons["Record voice"]
        reachBottomControl(record, in: app)
        record.tap()
        let deny = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Don’t Allow"]
        XCTAssertTrue(deny.waitForExistence(timeout: 8))
        deny.tap()
        let notice = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Microphone access is off")).firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save practice session"].exists)

        back(in: app)
        reachBottomControl(last, in: app, maxSwipes: 18)
        last.tap()
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        XCTAssertTrue(target.label.contains("cheaper"))
    }

    @MainActor
    func testShadowingStudioSavesRecordedPracticeAcrossRelaunch() throws {
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.terminate()
        app.resetAuthorizationStatus(for: .microphone)
        launchGuest(app)
        app.tabBars.buttons["Speak"].tap()
        let studio = app.buttons["speak-shadowing"]
        reachBottomControl(studio, in: app)
        studio.tap()
        let phrase = app.buttons["speaking-suggestion"]
        reachBottomControl(phrase, in: app)
        phrase.tap()

        let record = app.buttons["Record voice"]
        reachBottomControl(record, in: app)
        record.tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 8))
        allow.tap()
        let stop = app.buttons["Stop recording"]
        guard stop.waitForExistence(timeout: 16) else {
            let error = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Recording couldn’t start")).firstMatch
            if error.exists { throw XCTSkip("Simulator could not open an audio input.") }
            return XCTFail("Recording did not enter its active state.")
        }
        Thread.sleep(forTimeInterval: 2)
        stop.tap()

        let reference = app.buttons["A/B · Play reference"]
        reachBottomControl(reference, in: app)
        reference.tap()
        let myTake = app.buttons["A/B · Play my take"]
        XCTAssertTrue(myTake.waitForExistence(timeout: 5))
        waitForEnabled(myTake)
        myTake.tap()
        XCTAssertTrue(app.buttons["Stop replay"].waitForExistence(timeout: 3))

        let save = app.buttons["Save practice session"]
        reachBottomControl(save, in: app)
        save.tap()
        XCTAssertTrue(app.staticTexts["Practice saved"].waitForExistence(timeout: 5))

        app.terminate()
        launchGuest(app)
        app.tabBars.buttons["Speak"].tap()
        reachBottomControl(studio, in: app)
        studio.tap()
        let history = app.buttons["speaking-history"]
        reachBottomControl(history, in: app)
        history.tap()
        XCTAssertTrue(app.staticTexts["It's nice to meet you."].waitForExistence(timeout: 5))
    }

    @MainActor
    private func waitForEnabled(_ element: XCUIElement) {
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 12), .completed)
    }

    @MainActor
    func testTypedVocabularyReviewPersistsByLanguage() {
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        launchGuest(app)
        app.tabBars.buttons["Practice"].tap()
        let flashcards = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Vocabulary flashcards")).firstMatch
        reachBottomControl(flashcards, in: app)
        flashcards.tap()
        let translation = app.textFields["Type the translation"]
        reachBottomControl(translation, in: app)
        translation.tap()
        translation.typeText("definitely incorrect")
        let check = app.buttons["Check translation"]
        reveal(check, in: app)
        check.tap()
        XCTAssertTrue(app.staticTexts["Review this translation"].waitForExistence(timeout: 5))
        let save = app.buttons["Save review"]
        reachBottomControl(save, in: app)
        save.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Card 2 of")).firstMatch.waitForExistence(timeout: 5))

        app.terminate()
        launchGuest(app)
        app.tabBars.buttons["Practice"].tap()
        let streak = app.descendants(matching: .any).matching(identifier: "vocabulary-review-streak").firstMatch
        reachBottomControl(streak, in: app)
        XCTAssertTrue(streak.label.contains("1"), streak.label)

        app.tabBars.buttons["Home"].tap()
        switchCourse("Spanish", in: app)
        app.tabBars.buttons["Practice"].tap()
        reveal(streak, in: app)
        XCTAssertTrue(streak.label.contains("0"), streak.label)
    }

    @MainActor
    func testVoiceSettingsPreviewAndPersistPreferences() throws {
        let app = XCUIApplication()
        launchGuest(app)
        app.tabBars.buttons["Profile"].tap()
        let settings = app.staticTexts["Voice Settings"]
        reveal(settings, in: app)
        let speeds = app.segmentedControls["voice-speed"]
        let normal = speeds.buttons.element(boundBy: 0)
        let slow = speeds.buttons.element(boundBy: 1)
        XCTAssertTrue(normal.exists, app.debugDescription)
        reveal(normal, in: app)
        normal.tap()

        let english = app.buttons["voice-preview-en-US"]
        let spanish = app.buttons["voice-preview-es-MX"]
        reveal(english, in: app)
        reveal(spanish, in: app)
        guard english.isEnabled, spanish.isEnabled else {
            throw XCTSkip("Both practice languages need an installed system voice to test previews.")
        }

        reveal(english, in: app, up: false)
        english.tap()
        XCTAssertTrue(english.waitForExistence(timeout: 3))
        XCTAssertEqual(english.label, "Stop preview")
        english.tap()

        reveal(slow, in: app, up: false)
        slow.tap()
        reveal(spanish, in: app)
        spanish.tap()
        XCTAssertTrue(spanish.waitForExistence(timeout: 3))
        XCTAssertEqual(spanish.label, "Stop preview")

        let spanishPicker = app.buttons["voice-picker-es-MX"]
        reveal(spanishPicker, in: app, up: false)
        spanishPicker.tap()
        let alternate = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Mónica · es-ES")).firstMatch
        let hasAlternate = alternate.waitForExistence(timeout: 2)
        if hasAlternate {
            alternate.tap()
        } else {
            app.buttons["Automatic"].tap()
        }

        app.terminate()
        launchGuest(app)
        app.tabBars.buttons["Profile"].tap()
        reveal(slow, in: app)
        XCTAssertTrue(slow.isSelected)
        if hasAlternate {
            let chosen = app.staticTexts["voice-selected-es-MX"]
            reveal(chosen, in: app)
            XCTAssertTrue(chosen.label.hasPrefix("Mónica · es-ES"), chosen.label)
            spanishPicker.tap()
            app.buttons["Automatic"].tap()
            reveal(normal, in: app, up: false)
        }
        normal.tap()
    }

    @MainActor
    func testScriptedChatCanChangeLanguageAndContinueWithoutAI() {
        let app = XCUIApplication()
        launchGuest(app)
        reveal(app.buttons["home-ai"], in: app)
        app.buttons["home-ai"].tap()
        XCTAssertTrue(app.staticTexts["Scripted practice"].waitForExistence(timeout: 5))
        app.buttons["Conversation settings"].tap()
        app.buttons["conversation-language"].tap()
        app.buttons["Spanish"].tap()
        app.buttons["conversation-difficulty"].tap()
        app.buttons["Intermediate"].tap()
        app.buttons["Start new conversation"].tap()
        XCTAssertTrue(app.staticTexts["¡Hola! ¿Cómo te llamas y de dónde eres?"].waitForExistence(timeout: 5))

        let composer = app.descendants(matching: .any).matching(identifier: "conversation-draft").firstMatch
        XCTAssertTrue(composer.exists)
        composer.tap()
        composer.typeText("Hola, soy Luna.")
        app.buttons["Add response"].tap()
        XCTAssertTrue(app.staticTexts["Hola, soy Luna."].waitForExistence(timeout: 5))
        reveal(app.buttons["Next scripted prompt"], in: app)
        app.buttons["Next scripted prompt"].tap()
        XCTAssertTrue(app.staticTexts["¿Qué te gusta de tu ciudad?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Send to tutor"].exists)

        let settings = app.buttons["Conversation settings"]
        reveal(settings, in: app, up: false)
        settings.tap()
        app.buttons["conversation-scenario"].tap()
        app.buttons["Shopping"].tap()
        app.buttons["Start new conversation"].tap()
        let choice = app.buttons["¿Cuánto cuesta esto?"]
        reveal(choice, in: app)
        choice.tap()
        XCTAssertTrue(app.staticTexts["Cuesta doscientos pesos. ¿Se lo quiere probar?"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testMissionBranchesRestoresAndAwardsXPOnce() {
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        launchGuest(app)
        app.tabBars.buttons["Learn"].tap()
        let library = app.buttons["open-missions"]
        reachBottomControl(library, in: app)
        library.tap()
        let coffee = app.buttons["mission-coffee"]
        reachBottomControl(coffee, in: app)
        coffee.tap()
        let begin = app.buttons["Begin mission"]
        reachBottomControl(begin, in: app)
        begin.tap()

        let wrong = app.buttons["mission-option-opening-retry"]
        reachBottomControl(wrong, in: app)
        wrong.tap()
        XCTAssertTrue(app.staticTexts["Try a different reply"].waitForExistence(timeout: 5))
        let retry = app.buttons["Try again"]
        reachBottomControl(retry, in: app)
        retry.tap()
        let tea = app.buttons["mission-option-route-1"]
        reachBottomControl(tea, in: app)
        tea.tap()
        let advance = app.buttons["Continue"]
        reachBottomControl(advance, in: app)
        advance.tap()
        XCTAssertTrue(app.staticTexts["Of course. Black tea or green tea?"].waitForExistence(timeout: 5))

        app.terminate()
        launchGuest(app)
        let resume = app.buttons["home-mission-recommendation"]
        reachBottomControl(resume, in: app)
        resume.tap()
        XCTAssertTrue(app.staticTexts["Of course. Black tea or green tea?"].waitForExistence(timeout: 5))
        for _ in 0..<2 {
            let answer = app.buttons["mission-option-continue"]
            reachBottomControl(answer, in: app)
            answer.tap()
            reachBottomControl(advance, in: app)
            advance.tap()
        }
        XCTAssertTrue(app.staticTexts["Mission complete"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "mission-xp").firstMatch.label.contains("40"))

        app.terminate()
        launchGuest(app)
        let xp = app.descendants(matching: .any).matching(identifier: "home-xp").firstMatch
        XCTAssertTrue(xp.label.contains("40"))
        app.tabBars.buttons["Learn"].tap()
        reachBottomControl(library, in: app)
        library.tap()
        reachBottomControl(coffee, in: app)
        coffee.tap()
        XCTAssertTrue(app.staticTexts["Completion saved"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "mission-xp").firstMatch.exists)
    }

    @MainActor
    func testOnboardingCanCustomizeOrSkip() {
        let app = XCUIApplication()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["Get started"].waitForExistence(timeout: 6))
        app.buttons["Get started"].tap()
        let language = app.buttons["onboarding-language"]
        reveal(language, in: app)
        language.tap()
        app.buttons["Spanish"].tap()
        reveal(app.buttons["Start learning"], in: app)
        app.buttons["Start learning"].tap()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 6))
        let activeLanguage = app.buttons["home-language"]
        reveal(activeLanguage, in: app)
        XCTAssertTrue(activeLanguage.label.contains("Spanish"))

        app.terminate()
        app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        app.launch()
        let skip = app.buttons["Skip setup"]
        XCTAssertTrue(skip.waitForExistence(timeout: 6))
        reveal(skip, in: app)
        skip.tap()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 6))
        reveal(activeLanguage, in: app)
        XCTAssertTrue(activeLanguage.label.contains("English"))
    }

    @MainActor
    func testRecordingReplayAndTranscriptionAvailability() throws {
        let app = XCUIApplication()
        app.terminate()
        app.resetAuthorizationStatus(for: .microphone)
        launchGuest(app)
        openCoach(in: app)
        reveal(app.buttons["Record voice"], in: app)
        app.buttons["Record voice"].tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        XCTAssertTrue(allow.waitForExistence(timeout: 8))
        allow.tap()
        let stop = app.buttons["Stop recording"]
        guard stop.waitForExistence(timeout: 16) else {
            let inputError = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Recording couldn’t start")).firstMatch
            if inputError.exists { throw XCTSkip("Simulator could not open an audio input.") }
            XCTFail("Recording did not enter the active state.")
            return
        }
        // A short pause gives AVAudioRecorder enough frames to produce a replayable clip.
        Thread.sleep(forTimeInterval: 2)
        stop.tap()
        let replay = app.buttons["Replay my recording"]
        XCTAssertTrue(replay.waitForExistence(timeout: 5))
        reveal(replay, in: app)
        replay.tap()
        XCTAssertTrue(app.buttons["Stop replay"].waitForExistence(timeout: 2))
        app.buttons["Stop replay"].tap()
        let transcribe = app.buttons["Transcribe on device"]
        reveal(transcribe, in: app)
        transcribe.tap()
        let permission = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if permission.waitForExistence(timeout: 2) { permission.tap() }
        let outcome = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS[c] %@ OR label CONTAINS[c] %@ OR label CONTAINS[c] %@", "Recognized speech", "Speech recognition", "Speech couldn’t", "took too long")).firstMatch
        XCTAssertTrue(outcome.waitForExistence(timeout: 24))
        let another = app.buttons["Record another take"]
        reveal(another, in: app, up: false)
        another.tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 16))
        back(in: app)
        openCoach(in: app)
        XCTAssertTrue(app.buttons["Record voice"].waitForExistence(timeout: 5))
        XCTAssertFalse(stop.exists)
        XCTAssertFalse(replay.exists)
    }

    @MainActor
    func testRedesignedTabsInLightAndDark() {
        let app = XCUIApplication()
        launchGuest(app)
        let tabs = [
            ("Home", "Daily goal"),
            ("Learn", "Learning path"),
            ("Speak", "Find your voice"),
            ("Practice", "Practice"),
            ("Profile", "Guest learner")
        ]

        for appearance in ["Light", "Dark"] {
            app.tabBars.buttons["Profile"].tap()
            let theme = app.buttons["profile-theme"]
            reveal(theme, in: app)
            theme.tap()
            app.buttons[appearance].tap()
            for (tab, heading) in tabs {
                app.tabBars.buttons[tab].tap()
                reveal(app.staticTexts[heading], in: app, up: false)
            }
        }

        let theme = app.buttons["profile-theme"]
        reveal(theme, in: app)
        theme.tap()
        app.buttons["System"].tap()
    }

    @MainActor
    func testLearnTouchDragMovesFromFirstLessonToOffscreenLessons() {
        let app = XCUIApplication()
        launchGuest(app)
        app.tabBars.buttons["Learn"].tap()

        let firstLesson = app.buttons.matching(
            NSPredicate(format: "identifier IN %@", ["lesson-en-greetings", "lesson-es-greetings"])).firstMatch
        let lastLesson = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@", "Catch up with a friend")).firstMatch
        XCTAssertTrue(firstLesson.waitForExistence(timeout: 5))
        XCTAssertTrue(isAboveTabBar(firstLesson, in: app))
        XCTAssertFalse(isAboveTabBar(lastLesson, in: app))
        let initialY = firstLesson.frame.minY
        let tabBarY = app.tabBars.firstMatch.frame.minY

        // Use screen coordinates so element targeting cannot scroll a lesson into view.
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: firstLesson.frame.midX, dy: firstLesson.frame.midY))
        let end = start.withOffset(CGVector(dx: 0, dy: -220))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0)
        XCTAssertTrue(firstLesson.exists)
        XCTAssertLessThan(firstLesson.frame.minY, initialY - 100, "The first lesson should move upward after the drag.")

        let movedY = firstLesson.frame.minY
        let trail = origin.withOffset(CGVector(dx: firstLesson.frame.minX - 40, dy: firstLesson.frame.midY))
        trail.press(forDuration: 0.05, thenDragTo: trail.withOffset(CGVector(dx: 0, dy: -120)),
                    withVelocity: .slow, thenHoldForDuration: 0)
        XCTAssertLessThan(firstLesson.frame.minY, movedY - 45, "Starting a swipe on the trail artwork should still move content.")

        let lower = origin.withOffset(CGVector(dx: app.frame.midX, dy: tabBarY - 75))
        let upper = origin.withOffset(CGVector(dx: app.frame.midX, dy: 145))
        for _ in 0..<24 {
            if isAboveTabBar(lastLesson, in: app) { break }
            lower.press(forDuration: 0.05, thenDragTo: upper, withVelocity: .fast, thenHoldForDuration: 0)
        }
        XCTAssertTrue(isAboveTabBar(lastLesson, in: app))
        XCTAssertFalse(firstLesson.isHittable)
    }

    @MainActor
    func testScrollReachesTheEndOfEveryTabAndTheLessonControls() {
        let app = XCUIApplication()
        launchGuest(app)
        switchCourse("English", in: app)

        reachBottomControl(app.staticTexts["This week"], in: app)

        app.tabBars.buttons["Learn"].tap()
        let finalLesson = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@", "Catch up with a friend")).firstMatch
        reachBottomControl(finalLesson, in: app, maxSwipes: 24)

        app.tabBars.buttons["Speak"].tap()
        reachBottomControl(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Listening Practice")).firstMatch, in: app)
        let conversation = app.buttons["Start a conversation"]
        reveal(conversation, in: app, up: false)
        conversation.tap()
        let nextPrompt = app.buttons["Next scripted prompt"]
        let addResponse = app.buttons["Add response"]
        for _ in 0..<5 {
            reachBottomControl(nextPrompt, in: app)
            XCTAssertLessThanOrEqual(nextPrompt.frame.maxY, addResponse.frame.minY)
            nextPrompt.tap()
        }
        reveal(app.staticTexts["Scripted practice"], in: app, up: false)
        XCTAssertTrue(isAboveTabBar(addResponse, in: app))
        back(in: app)
        let coach = app.buttons["speak-coach"]
        reveal(coach, in: app)
        coach.tap()
        reachBottomControl(app.buttons["Record voice"], in: app)
        back(in: app)

        app.tabBars.buttons["Practice"].tap()
        reachBottomControl(app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Pronunciation coach")).firstMatch, in: app)

        app.tabBars.buttons["Profile"].tap()
        let bottomStat = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@", "Pronunciation phrases")).firstMatch
        reachBottomControl(bottomStat, in: app)

        app.tabBars.buttons["Home"].tap()
        reveal(app.buttons["home-language"], in: app, up: false)
        let start = app.buttons.matching(NSPredicate(format: "identifier IN %@", ["home-continue", "home-resume"])).firstMatch
        reachBottomControl(start, in: app)
        start.tap()
        let exerciseAction = app.buttons.matching(
            NSPredicate(format: "label IN %@", ["Check answer", "Next question", "Finish lesson"])).firstMatch
        reachBottomControl(exerciseAction, in: app)
    }

    @MainActor
    private func capturePortfolioScreen(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func reachBottomControl(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 10) {
        let scroll = app.scrollViews.firstMatch
        XCTAssertTrue(scroll.exists)
        for _ in 0..<maxSwipes {
            if isAboveTabBar(element, in: app) { return }
            if app.frame.height < 750 {
                // A fast fling can skip a whole card on a compact viewport.
                let towardTop = element.exists && element.frame.midY < app.frame.midY
                let lower = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.74))
                let upper = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.32))
                let start = towardTop ? upper : lower
                let end = towardTop ? lower : upper
                start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0)
            } else {
                scroll.swipeUp(velocity: .fast)
            }
        }
        XCTAssertTrue(isAboveTabBar(element, in: app), "Could not scroll to \(element)")
    }

    @MainActor
    private func isAboveTabBar(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        element.exists && element.isHittable &&
            element.frame.maxY <= app.tabBars.firstMatch.frame.minY + 1
    }

    @MainActor
    private func launchGuest(_ app: XCUIApplication) {
        if app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] == nil {
            app.launchEnvironment["FLUENTUP_UI_TEST_STORE"] = UUID().uuidString
        }
        app.launch()
        let start = app.buttons["Get started"]
        if start.waitForExistence(timeout: 3) {
            start.tap()
            reveal(app.buttons["Start learning"], in: app)
            app.buttons["Start learning"].tap()
        }
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 6))
    }

    @MainActor
    private func openCoach(in app: XCUIApplication) {
        app.tabBars.buttons["Speak"].tap()
        reveal(app.buttons["speak-coach"], in: app)
        app.buttons["speak-coach"].tap()
        XCTAssertTrue(app.navigationBars["Pronunciation Coach"].exists)
    }

    @MainActor
    private func switchCourse(_ name: String, in app: XCUIApplication) {
        let picker = app.buttons["home-language"]
        let course = app.buttons["course-\(name.lowercased())"]
        reveal(picker, in: app, up: false)
        picker.tap()
        if !course.waitForExistence(timeout: 3) && picker.isHittable {
            picker.tap()
        }
        XCTAssertTrue(course.waitForExistence(timeout: 5))
        course.tap()
        XCTAssertTrue(app.buttons["home-language"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["home-language"].label.contains(name))
    }

    @MainActor
    private func assertCompleted(_ value: String, in app: XCUIApplication) {
        let metric = app.descendants(matching: .any)["home-lessons"]
        XCTAssertTrue(metric.waitForExistence(timeout: 5))
        XCTAssertTrue(metric.label.contains(value), metric.label)
    }

    @MainActor
    private func checkDestination(_ id: String, title: String, in app: XCUIApplication) {
        reveal(app.buttons[id], in: app)
        app.buttons[id].tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 3))
        back(in: app)
    }

    @MainActor
    private func back(in app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, up: Bool = true) {
        for _ in 0..<5 where !element.isHittable {
            if up { app.swipeUp() } else { app.swipeDown() }
        }
        XCTAssertTrue(element.isHittable, "Could not reach \(element)")
    }
}
