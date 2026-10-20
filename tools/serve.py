#!/usr/bin/env python3
"""Serves a Haylen app to Haylen Runner on the local network with hot reload, and prints the QR code of the link that opens the runner.

It runs "haylen app serve <app>" with the options it does not know, which serves the zip of the package and its development server behind the token of the run, and shows its output and its keys as they are. Once the address of the zip shows, it prints the QR code of the link "haylen-runner://open/url/<address>", which the camera of a phone opens in the runner, and which the scanner of the runner reads too. It uses the standard library of Python alone.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import urllib.parse

from qr_code import QrCode


class Serve:
    """The command that serves an app to the runner and prints the QR code of its link."""

    SCHEME = "haylen-runner"
    ESCAPES = re.compile(r"\x1b\[[0-9;]*m")
    ADDRESS = re.compile(r"http://\S+/haylen/[0-9a-f]+/app\.zip")

    @staticmethod
    def runner_link(address: str) -> str:
        """The link that opens Haylen Runner with the address of the zip of an app."""
        return f"{Serve.SCHEME}://open/url/{urllib.parse.quote(address, safe='')}"

    @staticmethod
    def shows_color(stream) -> bool:
        """Tells whether a stream prints color, by the same rule as the command haylen: never with "NO_COLOR", always with "FORCE_COLOR", and otherwise on a terminal that is not "dumb"."""
        if os.environ.get("NO_COLOR"):
            return False
        return bool(os.environ.get("FORCE_COLOR")) or (stream.isatty() and os.environ.get("TERM") != "dumb")

    @staticmethod
    def follow(lines, output, color: bool) -> str | None:
        """Prints the lines of the server as they come, and the QR code of the link once the address of the zip shows, and returns that address."""
        address = None
        for line in lines:
            output.write(line)
            output.flush()
            found = Serve.ADDRESS.search(Serve.ESCAPES.sub("", line))
            if address is None and found:
                address = found[0]
                link = Serve.runner_link(address)
                output.write("\n" + "\n".join(QrCode(link).lines(color)) + "\n\n")
                output.write(f"  Scan the code with the camera of the device or the scanner of Haylen Runner, or open the link {link}\n\n")
                output.flush()
        return address

    @staticmethod
    def main() -> int:
        parser = argparse.ArgumentParser(
            description='Serve a Haylen app to Haylen Runner with hot reload, and print the QR code of the link that opens the runner. Every other option goes to "haylen app serve", such as "--port" and "--host".'
        )
        parser.add_argument("app", help="The folder of the Haylen app.")
        parser.add_argument("--haylen", default="haylen", help='The command haylen of a checkout of Haylen, "haylen" on the path by default.')
        options, rest = parser.parse_known_args(sys.argv[1:])
        command = shutil.which(options.haylen)
        if command is None:
            print(f'The command "{options.haylen}" is not on the path. Put the root of a checkout of Haylen on the path, or name its command haylen with "--haylen".', file=sys.stderr)
            return 1

        color = Serve.shows_color(sys.stdout)
        environment = {**os.environ, "FORCE_COLOR": "1"} if color else {**os.environ, "NO_COLOR": "1"}
        # The server reads its keys from the terminal, which it shares with this script.
        with subprocess.Popen(
            [command, "app", "serve", options.app, *rest], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", env=environment
        ) as server:
            try:
                Serve.follow(server.stdout, sys.stdout, color)
            except KeyboardInterrupt:
                server.terminate()
            return server.wait()


if __name__ == "__main__":
    sys.exit(Serve.main())
