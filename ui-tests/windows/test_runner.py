import os
import subprocess
import urllib.parse
from pathlib import Path

from haylen_ui_test_case import HaylenUiTestCase


class RunnerTests(HaylenUiTestCase):
    """The flow of the runner on Windows with the probe app of `ui-tests/probe`, which `tools/ui-tests.py` serves while the tests run and names in `RUNNER_ADDRESS`, `RUNNER_PROBE` and `RUNNER_PROBE_ZIP`. Each link reaches the runner as Windows hands over a link of its scheme: a new process of the app with the link after `--link`, which hands it to the runner that runs. The tests open the probe by the link of its address and of the paths of its zip and its folder, check that it has no native access and that a save reloads it, leave it with a hold of Escape, and check the message of each link that the runner refuses."""

    VK_ESCAPE = 0x1B
    FIRST = "First version"
    SECOND = "Second version"
    HOME = "Address of the app"

    def setup_method(self) -> None:
        self.address = RunnerTests.setting("RUNNER_ADDRESS")
        self.probe = RunnerTests.setting("RUNNER_PROBE")
        self.probe_zip = RunnerTests.setting("RUNNER_PROBE_ZIP")
        self.message = Path(self.probe) / "source" / "message.lua"
        self.changed_message = False
        super().setup_method()

    def teardown_method(self) -> None:
        super().teardown_method()
        if self.changed_message:
            self.write(RunnerTests.FIRST)

    @staticmethod
    def setting(name: str) -> str:
        value = os.environ.get(name)
        assert value, f'Run the UI tests of the runner with "tools/ui-tests.py", which serves the probe and names it in "{name}".'
        return value

    @staticmethod
    def encoded(value: str) -> str:
        return urllib.parse.quote(value, safe="")

    def write(self, text: str) -> None:
        self.message.write_text(f"return {{text = '{text}'}}\n", encoding="utf-8")

    def open_link(self, link: str) -> None:
        """Starts a new process of the runner with the link, as Windows does for a link of its scheme, which hands the link to the runner that runs and ends."""
        subprocess.run([os.environ["HAYLEN_UI_APP"], "--link", link], check=True, timeout=HaylenUiTestCase.TIMEOUT)

    def return_to_the_runner(self) -> None:
        self.hold_until(RunnerTests.VK_ESCAPE, RunnerTests.HOME)

    def test_a_link_opens_the_app_with_hot_reload_and_a_hold_of_escape_comes_back(self) -> None:
        self.wait_for(RunnerTests.HOME)
        self.open_link("haylen-runner://open/url/" + RunnerTests.encoded(self.address))
        self.wait_for(RunnerTests.FIRST)
        self.wait_for("No native access", timeout=1)
        self.save_screenshot("probe")
        self.changed_message = True
        self.write(RunnerTests.SECOND)
        self.wait_for(RunnerTests.SECOND)
        self.save_screenshot("reloaded")
        self.return_to_the_runner()

    def test_a_link_with_a_path_opens_a_zip_and_a_folder(self) -> None:
        """A link that arrives while the probe plays ends it, so the runner hears the next link. A path where nothing exists shows what to link to instead."""
        self.wait_for(RunnerTests.HOME)
        self.open_link("haylen-runner://open/path/" + RunnerTests.encoded(self.probe_zip))
        self.wait_for(RunnerTests.FIRST)
        self.wait_for("No native access", timeout=1)
        self.save_screenshot("zip-path")
        self.open_link("haylen-runner://open/path/" + RunnerTests.encoded(self.probe + "-missing"))
        self.wait_for_start("Nothing exists at")
        self.save_screenshot("missing-path")
        self.open_link("haylen-runner://open/path/" + RunnerTests.encoded(self.probe))
        self.wait_for(RunnerTests.FIRST)
        self.save_screenshot("folder-path")
        self.return_to_the_runner()

    def test_a_malformed_link_says_what_to_write(self) -> None:
        self.wait_for(RunnerTests.HOME)
        self.open_link("haylen-runner://open/zip/" + RunnerTests.encoded(self.address))
        self.wait_for_start("The runner does not know the link")
        self.save_screenshot("unknown-link")
        self.open_link("haylen-runner://open/url/" + RunnerTests.encoded("ftp://example.com/app.zip"))
        self.wait_for_start("The link names no address of a zip file")
        self.open_link("haylen-runner://open/path/" + RunnerTests.encoded(self.probe + "\\haylen.json"))
        self.wait_for_start("The file")
        self.save_screenshot("file-path")
