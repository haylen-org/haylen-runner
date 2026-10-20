package com.haylen.app.uitests

import android.content.pm.PackageManager
import android.os.Build
import android.view.KeyEvent
import androidx.test.uiautomator.By
import java.util.regex.Pattern
import org.json.JSONObject
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeFalse
import org.junit.Assume.assumeTrue
import org.junit.Test

// The flow of the runner on Android phones, tablets and TVs with the probe app of `ui-tests/probe`, which `tools/ui-tests.py` serves while the tests run and whose address it writes to a file of the device that the tests read. The tests open the probe by a link of the runner, as the camera, a browser or another app does, check that it has no native access and come back to the runner, check the message of each link that the runner refuses, and check the layout of each kind of device: the bars of a phone or a tablet in both orientations, and the tabs of a TV that the remote drives by focus with the holds of Back and Play/Pause that leave a project.
class RunnerTests : HaylenUiTestCase() {
    companion object {
        const val SETTINGS = "/data/local/tmp/haylen-runner-ui-tests.json"
        const val ALLOW = "permission_allow_button"
        const val HOLD = 2500
    }

    val address: String by lazy {
        val text = device.executeShellCommand("cat $SETTINGS").trim()
        assertTrue("Run the UI tests of the runner with \"tools/ui-tests.py\", which serves the probe and writes its address to \"$SETTINGS\".", text.startsWith("{"))
        JSONObject(text).getString("address")
    }

    // Whether the device is a TV, which the runner shows with tabs at the top instead of the bars of a phone or a tablet.
    fun isTv(): Boolean = instrumentation.context.packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)

    // Percent-encodes every character but letters and digits, as the links of the runner carry their values.
    fun encoded(value: String): String {
        val encoded = StringBuilder()
        for (byte in value.toByteArray(Charsets.UTF_8)) {
            val character = byte.toInt().toChar()
            if (byte >= 0 && character.isLetterOrDigit()) {
                encoded.append(character)
            } else {
                encoded.append("%%%02X".format(byte.toInt() and 0xFF))
            }
        }
        return encoded.toString()
    }

    // Opens a link of the runner, as the camera, a browser or another app does. The link holds no space or quote, since its values are percent-encoded, and the command runs without a shell.
    fun openLink(link: String) {
        device.executeShellCommand("am start -a android.intent.action.VIEW -d $link $identifier")
    }

    // Opens the probe by the link of its address, allows the local network where Android asks for it, and waits until the probe shows without native access.
    fun openTheProbe() {
        openLink("haylen-runner://open/url/" + encoded(address))
        val asked = poll { device.hasObject(permissionControl(ALLOW)) || element("First version") != null }
        assertTrue("Neither the probe nor the prompt of the local network shows. ${describeScreen()}", asked)
        if (element("First version") == null) {
            answerPermission(ALLOW)
        }

        waitFor("First version")
        waitFor("No native access")
    }

    // Holds a key of the remote as a person does, which ends the project that plays, and waits for the runner.
    fun holdKey(key: Int) {
        device.executeShellCommand("input keyevent --duration $HOLD $key")
        waitFor("Address of the app")
    }

    // Moves the focus with the arrows of the remote and presses select once the control with the label holds the focus.
    fun activate(label: String, vararg arrows: Int) {
        for (arrow in arrows) {
            device.pressKeyCode(arrow)
            device.waitForIdle(IDLE_TIMEOUT)
        }

        waitUntil("The focus does not reach \"$label\".") { element(label)?.isFocused == true }
        device.pressDPadCenter()
    }

    @Test
    fun aLinkOpensTheProjectWithoutNativeAccessAndTheRunnerComesBack() {
        waitFor("Address of the app")
        openTheProbe()
        saveScreenshot("probe")

        if (isTv()) {
            assumeTrue("Android 13 reports only the release of the back button of a remote, so no hold of Back reaches the app there.", Build.VERSION.SDK_INT != Build.VERSION_CODES.TIRAMISU)
            holdKey(KeyEvent.KEYCODE_BACK)
        } else {
            tap("Quit to the runner")
            waitFor("Address of the app")
        }
        saveScreenshot("back-to-the-runner")
    }

    // A link that names no project, or a path on a device whose files the runner reaches only through the pickers of the system, shows what to write instead and opens nothing.
    @Test
    fun aMalformedLinkSaysWhatToWrite() {
        waitFor("Address of the app")
        openLink("haylen-runner://open/zip/" + encoded(address))
        waitFor(Pattern.compile("The runner does not know the link.*"))
        saveScreenshot("unknown-link")
        openLink("haylen-runner://open/url/" + encoded("ftp://example.com/app.zip"))
        waitFor(Pattern.compile("The link names no address of a zip file.*"))
        openLink("haylen-runner://open/path/" + encoded("/sdcard/Download/probe"))
        waitFor(Pattern.compile("A link with a path opens a project on macOS, Windows and Linux.*"))
        saveScreenshot("path-link")
    }

    // A TV shows tabs at the top and no bars, Local button or scanner, while a phone and a tablet show the toolbar with Local and History, the footer with the privacy policy and the scanner of Google Play services.
    @Test
    fun theLayoutFitsTheKindOfDevice() {
        waitFor("Address of the app")
        waitFor("Open")

        if (isTv()) {
            waitFor("Home")
            waitFor("History")
            assertNull("A TV shows no footer with the privacy policy.", element("Privacy policy"))
            assertNull("A TV shows no Local button, since its system has no pickers of files.", element("Local"))
            assertNull("A TV has no camera to scan a code with.", element("Scan QR code"))
            saveScreenshot("tv-home")
            return
        }

        waitFor("Local")
        waitFor("History")
        waitFor("Privacy policy")
        waitFor("Scan QR code")
        saveScreenshot("home")
    }

    // A phone and a tablet turn the runner with the device, and the form and the bars stay on the screen in both orientations.
    @Test
    fun theHomeFitsBothOrientations() {
        assumeFalse("A TV keeps one orientation, so it has no turn to check.", isTv())

        for (rotation in listOf(1, 0)) {
            turnDevice(rotation)
            val window = waitFor(By.pkg(identifier).depth(0), "the window of the runner").visibleBounds
            for (label in listOf("Address of the app", "Open", "History", "Privacy policy")) {
                val bounds = waitFor(label).visibleBounds
                assertTrue("\"$label\" leaves the window in the rotation $rotation.", !bounds.isEmpty && window.contains(bounds))
            }
            saveScreenshot("home-rotation-$rotation")
        }
    }

    // The history of a phone or a tablet opens from the toolbar, and each removal asks first.
    @Test
    fun theHistoryRemovesAndClearsTheProjects() {
        assumeFalse("A TV keeps its history in a tab, which the test of the remote checks.", isTv())
        openTheProbe()
        tap("Quit to the runner")

        tap("History")
        waitFor(Pattern.compile("Haylen Probe.*"))
        saveScreenshot("history")
        tap("Remove Haylen Probe")
        waitFor("Remove this project?")
        tap("Cancel")
        waitFor("Remove Haylen Probe")

        tap("Clear history")
        waitFor("Clear project history?")
        tap("Clear")
        waitUntil("The history still shows the probe.") { element("Remove Haylen Probe") == null }
        waitForStart("No projects yet")
        tap("Back")
        waitFor("Address of the app")
    }

    // History is a tab at the top of a TV, whose rows the remote reaches by focus: the row opens its project, its Remove button asks first, and Clear history asks too. A hold of Play/Pause leaves a project as a hold of Back does.
    @Test
    fun theRemoteOpensAndRemovesTheProjectsOfTheHistory() {
        assumeTrue("Only a TV shows the history as a tab that the remote drives.", isTv())
        waitFor("Address of the app")
        openTheProbe()
        holdKey(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)

        // The focus goes from Open up to the field and the tabs, and right to History.
        activate("History", KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_RIGHT)
        waitFor("Clear history")
        waitFor("Remove Haylen Probe")
        saveScreenshot("tv-history")

        activate("Haylen Probe", KeyEvent.KEYCODE_DPAD_DOWN)
        waitFor("First version")
        holdKey(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)

        activate("History", KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_RIGHT)
        activate("Remove Haylen Probe", KeyEvent.KEYCODE_DPAD_DOWN, KeyEvent.KEYCODE_DPAD_RIGHT)
        waitFor("Remove this project?")
        saveScreenshot("tv-remove-confirmation")
        activate("Cancel")
        waitUntil("The confirmation stays after Cancel.") { element("Remove this project?") == null }

        activate("Clear history", KeyEvent.KEYCODE_DPAD_DOWN)
        waitFor("Clear project history?")
        activate("Clear", KeyEvent.KEYCODE_DPAD_RIGHT)
        waitUntil("The history still shows the probe.") { element("Remove Haylen Probe") == null }
        waitForStart("No projects yet")
        saveScreenshot("tv-history-cleared")
    }
}
