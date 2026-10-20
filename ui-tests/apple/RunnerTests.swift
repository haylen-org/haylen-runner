import XCTest
#if os(macOS)
import AppKit
#endif

// The flow of the runner with the probe app of `ui-tests/probe`, which `haylen app serve ui-tests/probe` serves while the tests run: the address, the folder and a zip of the probe reach the tests as `RUNNER_ADDRESS`, `RUNNER_PROBE` and `RUNNER_PROBE_ZIP`, through the prefix `TEST_RUNNER_` of xcodebuild. The tests open the probe by its link or its typed address, check that it has no native access, change its source to check the hot reload, come back to the runner and find it in the history with its name, then remove it. They also open the folder and the zip by the links of their paths on a Mac and check the message of each link that the runner refuses.
class RunnerTests: HaylenUiTestCase {
    var address: String!
    var probe: String!
    var probeZip: String!
    var message: URL!
    var changedMessage = false

    override func setUp() async throws {
        let environment = ProcessInfo.processInfo.environment
        address = try XCTUnwrap(environment["RUNNER_ADDRESS"], "Serve the Runner probe with tools/ui-tests.py.")
        probe = try XCTUnwrap(environment["RUNNER_PROBE"], "The test launcher must provide the probe folder.")
        probeZip = try XCTUnwrap(environment["RUNNER_PROBE_ZIP"], "The test launcher must provide the zip of the probe.")
        message = URL(fileURLWithPath: probe).appendingPathComponent("source/message.lua")
        try await super.setUp()
    }

    // The probe keeps its first version for the next test once a test changed it.
    override func tearDownApp() throws {
        try super.tearDownApp()
        if changedMessage {
            try write("First version")
        }
    }

    func write(_ text: String) throws {
        try "return {text = '\(text)'}\n".write(to: message, atomically: true, encoding: .utf8)
    }

    func encoded(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
    }

    // Opens a link of the runner, as the camera, a browser or another app does.
    func openLink(_ link: String) {
#if os(macOS)
        // Every build of the runner on this Mac registers its scheme, so the link goes to the bundle that this run built.
        guard let bundle = Self.info["HaylenUIAppPath"] as? String else {
            XCTFail("Build the UI tests with \"haylen app test\", which names the app they drive.")
            return
        }
        let opened = expectation(description: "The runner received the link.")
        NSWorkspace.shared.open([URL(string: link)!], withApplicationAt: URL(fileURLWithPath: bundle), configuration: NSWorkspace.OpenConfiguration()) { _, error in
            XCTAssertNil(error, "The runner did not receive the link.")
            opened.fulfill()
        }
        wait(for: [opened], timeout: Self.timeout)
#else
        app.open(URL(string: link)!)
#endif
#if os(iOS) || os(tvOS)
        // The system asks whether the link opens the runner.
        let open = Self.system.buttons["Open"]
        if open.waitForExistence(timeout: 10) {
#if os(tvOS)
            focus(open, in: Self.system)
            XCUIRemote.shared.press(.select)
#else
            open.tap()
#endif
        }
#endif
    }

    func playTheProbeWithHotReload() throws {
        if !element("First version").waitForExistence(timeout: Self.timeout) {
            try saveScreenshot("not-opened")
        }
        waitFor(element("First version"), timeout: 1)
        // The runner launches the probe without native access.
        waitFor(element("No native access"), timeout: 1)
        try saveScreenshot("probe")
        changedMessage = true
        try write("Second version")
        waitFor(element("Second version"))
        try saveScreenshot("reloaded")
    }

#if !os(tvOS)
    func checkHistoryAndClearTheProbe(removeOne: Bool = false) throws {
        tap("History")
        waitFor(element(matching: "Haylen Probe.*"))
        try saveScreenshot("history")
        tap("Remove Haylen Probe")
        waitFor(element("Remove this project?"))
        tap("Cancel")
        waitFor(element("Remove Haylen Probe"))

        if removeOne {
            tap("Remove Haylen Probe")
            waitFor(element("Remove this project?"))
            tap("Remove")
            waitUntil("The history still shows the removed probe.") { !element("Remove Haylen Probe").exists }
            return
        }

        tap("Clear history")
        waitFor(element("Clear project history?"))
        try saveScreenshot("clear-confirmation")
        tap("Cancel")
        waitFor(element("Remove Haylen Probe"))
        tap("Clear history")
        waitFor(element("Clear project history?"))
        tap("Clear")
        waitUntil("The history still shows the probe.") { !element("Remove Haylen Probe").exists }
        try saveScreenshot("removed")
    }
#endif

#if os(iOS)
    func testTheHomeAndHistoryFitInBothOrientations() throws {
        defer { XCUIDevice.shared.orientation = .portrait }

        for orientation: UIDeviceOrientation in [.portrait, .landscapeLeft] {
            let landscape = orientation.isLandscape
            let suffix = landscape ? "landscape" : "portrait"
            XCUIDevice.shared.orientation = orientation
            waitUntil("The app window did not rotate to \(suffix).") {
                let frame = app.windows.firstMatch.frame
                return landscape ? frame.width > frame.height : frame.height > frame.width
            }

            waitFor(element("Address of the app"))
            let open = waitFor(element("Open"))
            let scan = waitFor(element("Scan QR code"))
            XCTAssertLessThan(open.frame.maxY, app.windows.firstMatch.frame.maxY)
            XCTAssertEqual(open.frame.width, scan.frame.width, accuracy: 1)
            try saveScreenshot("home-\(suffix)")

            tap("Open")
            let addressError = element(matching: "Type the address of a zip file.*")
            let errorLabel = waitFor(addressError)
            let footer = waitFor(element("Privacy policy"))
            XCTAssertLessThan(errorLabel.frame.maxY, footer.frame.minY)
            try saveScreenshot("home-error-\(suffix)")
            tap("History")
            let back = waitFor(element("Back"))
            XCTAssertGreaterThanOrEqual(back.frame.width, 44)
            waitUntil("Home stayed visible when History opened.") { !element("Address of the app").exists }
            XCTAssertFalse(addressError.exists)
            try saveScreenshot("history-\(suffix)")
            tap("Back")
            waitFor(element("Address of the app"))
            waitFor(addressError)

            tap("Local")
            waitFor(element("Open a local project"))
            waitFor(element("Open ZIP"))
            waitFor(element("Open folder"))
            try saveScreenshot("local-files-\(suffix)")
            tap("Cancel")
            waitUntil("Local files stayed visible after Cancel.") { !element("Open a local project").exists }
        }
    }
#endif

#if os(iOS) || os(visionOS)
    func testALinkOpensTheAppWithHotReloadAndTheAppQuitsBackToTheRunner() throws {
        openLink("haylen-runner://open/url/" + encoded(address))
        try playTheProbeWithHotReload()
        tap("Quit to the runner")
        try checkHistoryAndClearTheProbe()
    }

    // A link that names no project, or a path on a device whose files the runner reaches only through the pickers of the system, shows what to write instead and opens nothing.
    func testAMalformedLinkSaysWhatToWrite() throws {
        waitFor(element("Address of the app"))
        openLink("haylen-runner://open/zip/" + encoded(address))
        waitFor(element(matching: "The runner does not know the link.*"))
        try saveScreenshot("unknown-link")
        openLink("haylen-runner://open/url/" + encoded("ftp://example.com/app.zip"))
        waitFor(element(matching: "The link names no address of a zip file.*"))
        openLink("haylen-runner://open/path/" + encoded(probe))
        waitFor(element(matching: "A link with a path opens a project on macOS, Windows and Linux.*"))
        try saveScreenshot("path-link")
    }

    func typeAddressOnKeyboard() {
        let keyboard = app.keyboards.firstMatch
        let center = CGVector(dx: 0.5, dy: 0.5)

        // The keyboard of an iPad shows some characters and the key "more" twice, and both keys of a pair do the same.
        for character in address {
            let key = keyboard.keys[String(character)].firstMatch
            if !key.exists {
                waitFor(keyboard.keys["more"].firstMatch).coordinate(withNormalizedOffset: center).tap()
            }

            waitFor(key).coordinate(withNormalizedOffset: center).tap()
        }
    }

    func testATypedAddressOpensTheApp() throws {
        tap("Address of the app")
        waitFor(app.keyboards.firstMatch)
        typeAddressOnKeyboard()
        waitFor(app.keyboards.buttons["Go"]).tap()
        try playTheProbeWithHotReload()
        tap("Quit to the runner")
        try checkHistoryAndClearTheProbe(removeOne: true)
    }
#endif

#if os(macOS)
    // A link with the path of a zip or a folder opens the project from this computer, and a link that arrives while the probe plays ends it, so the runner hears the next link. A path where nothing exists shows what to link to instead.
    func testALinkWithAPathOpensAZipAndAFolder() throws {
        waitFor(element("Address of the app"))
        openLink("haylen-runner://open/path/" + encoded(probeZip))
        waitFor(element("First version"))
        waitFor(element("No native access"), timeout: 1)
        try saveScreenshot("zip-path")
        let missing = probe + "-missing"
        openLink("haylen-runner://open/path/" + encoded(missing))
        waitFor(element(matching: "Nothing exists at .*"))
        try saveScreenshot("missing-path")
        openLink("haylen-runner://open/path/" + encoded(probe))
        waitFor(element("First version"))
        try saveScreenshot("folder-path")
    }
#endif

#if os(tvOS)
    // Holds play and pause of the remote, which leaves the probe whatever it does, and waits for the runner.
    func holdPlayAndPause() {
        XCUIRemote.shared.press(.playPause, forDuration: 2.5)
        waitFor(element("Address of the app"))
        settle()
    }

    // The remote types the address with the keyboard of the system, and a hold of its play and pause button leaves the probe, which the probe cannot take. The runner then shows the probe among the recent projects under the form, which open it again.
    func testTheRemoteTypesTheAddressAndAHoldOfPlayAndPauseComesBack() throws {
        let remote = XCUIRemote.shared
        waitFor(element("Address of the app"))
        waitUntil("The URL form remained disabled.") { element("Open").isEnabled }
        try saveScreenshot("home")
        remote.press(.up)
        try saveScreenshot("field-focused")
        remote.press(.select)
        waitFor(app.keyboards.firstMatch)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        try saveScreenshot("keyboard")
        app.typeText(address)
        try saveScreenshot("typed")
        remote.press(.menu)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        remote.press(.down)
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        try saveScreenshot("open-focused")
        remote.press(.select)
        try playTheProbeWithHotReload()
        holdPlayAndPause()

        waitFor(element("Recent projects"))
        try saveScreenshot("home-recent")
        // The probe now serves the version that the hot reload wrote.
        activate("Haylen Probe", after: [.down])
        waitFor(element("Second version"))
        holdPlayAndPause()
    }

    // History is a tab at the top, whose rows the remote reaches by focus: the row opens its project, its Remove button asks first, and Clear history beside the title asks too.
    func testTheRemoteOpensAndRemovesTheProjectsOfTheHistory() throws {
        openLink("haylen-runner://open/url/" + encoded(address))
        waitFor(element("First version"))
        holdPlayAndPause()

        // The focus goes from Open up to the field and the tabs, and right to History.
        activate("History", after: [.up, .up, .right])
        waitFor(element("Clear history"))
        waitFor(element("Remove Haylen Probe"))
        try saveScreenshot("history")

        activate("Haylen Probe", after: [.down])
        waitFor(element("First version"))
        holdPlayAndPause()

        activate("History", after: [.up, .up, .right])
        activate("Remove Haylen Probe", after: [.down, .right])
        waitFor(element("Remove this project?"))
        try saveScreenshot("remove-confirmation")
        activate("Cancel")
        waitUntil("The confirmation stayed after Cancel.") { !element("Remove this project?").exists }
        waitFor(element("Remove Haylen Probe"))

        activate("Clear history", after: [.down])
        waitFor(element("Clear project history?"))
        try saveScreenshot("clear-confirmation")
        activate("Cancel")
        waitUntil("The confirmation stayed after Cancel.") { !element("Clear project history?").exists }

        activate("Remove Haylen Probe", after: [.up, .right])
        waitFor(element("Remove this project?"))
        activate("Remove", after: [.right])
        waitUntil("The history still shows the removed probe.") { !element("Remove Haylen Probe").exists }
        waitFor(element(startingWith: "No projects yet"))
        try saveScreenshot("removed")
    }
#endif
}
