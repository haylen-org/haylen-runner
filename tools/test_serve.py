"""Tests of the serve tool of Haylen Runner: the link it makes and how it follows the output of "haylen app serve"."""

import io
import unittest
import urllib.parse

from serve import Serve


class ServeTest(unittest.TestCase):
    ADDRESS = "http://192.168.1.20:8000/haylen/0123456789ab/app.zip"

    def test_the_link_carries_the_address_of_the_zip(self):
        link = Serve.runner_link(self.ADDRESS)
        self.assertEqual(link, "haylen-runner://open/url/http%3A%2F%2F192.168.1.20%3A8000%2Fhaylen%2F0123456789ab%2Fapp.zip")
        self.assertEqual(urllib.parse.unquote(link.removeprefix("haylen-runner://open/url/")), self.ADDRESS)

    def test_the_code_follows_the_address_that_the_server_prints_in_color_or_not(self):
        for address_line in (f"  Address     {self.ADDRESS}\n", f"  \x1b[2mAddress\x1b[0m     \x1b[4m{self.ADDRESS}\x1b[0m\n"):
            output = io.StringIO()
            found = Serve.follow(["  App         Demo\n", address_line, "  r  Reload what changed\n"], output, False)
            self.assertEqual(found, self.ADDRESS)
            text = output.getvalue()
            self.assertLess(text.index(address_line), text.index("█"))
            self.assertLess(text.index(Serve.runner_link(self.ADDRESS)), text.index("  r  Reload what changed"))
        self.assertIsNone(Serve.follow(["Error: The folder does not exist.\n"], io.StringIO(), False))


if __name__ == "__main__":
    unittest.main()
