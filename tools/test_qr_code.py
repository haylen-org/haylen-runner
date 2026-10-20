"""Tests of the QR encoder that the serve tool of Haylen Runner prints its link with."""

import unittest

from qr_code import QrCode
from serve import Serve


class QrCodeTest(unittest.TestCase):
    # The QR code of "Haylen Runner", which the barcode reader of macOS decodes back to the text.
    KNOWN = (
        "#######..#....#######",
        "#.....#...#...#.....#",
        "#.###.#.#.#...#.###.#",
        "#.###.#.##.#..#.###.#",
        "#.###.#.#...#.#.###.#",
        "#.....#.#.##..#.....#",
        "#######.#.#.#.#######",
        "........###..........",
        "#.#####..###..#####..",
        "........#...#.....#.#",
        "####..#...#.#.#..###.",
        "..#.##.###...#.#.##..",
        "...#..#####.####.#..#",
        "........##.#.#.##....",
        "#######....###.#.###.",
        "#.....#.######.#####.",
        "#.###.#.#..##.#.#..##",
        "#.###.#.#....#####...",
        "#.###.#.#####.#...#..",
        "#.....#......#...##..",
        "#######.##.#..#....#.",
    )

    def test_a_code_holds_its_text_in_the_smallest_version(self):
        self.assertEqual(tuple("".join("#" if dark else "." for dark in row) for row in QrCode("Haylen Runner").modules), self.KNOWN)
        self.assertEqual(QrCode("a" * 14).version, 1)
        self.assertEqual(QrCode("a" * 15).version, 2)
        self.assertEqual(QrCode("a" * 2331).version, 40)
        with self.assertRaisesRegex(ValueError, "longer than a QR code holds"):
            QrCode("a" * 2332)

    def test_a_large_code_carries_its_version_in_both_corners(self):
        code = QrCode(Serve.runner_link("http://192.168.1.20:8000/haylen/0123456789ab/app.zip") * 3)
        self.assertGreaterEqual(code.version, 7)
        near = [code.modules[index // 3][code.size - 11 + index % 3] for index in range(18)]
        far = [code.modules[code.size - 11 + index % 3][index // 3] for index in range(18)]
        self.assertEqual(near, far)
        self.assertEqual(sum(bit << index for index, bit in enumerate(near)) >> 12, code.version)

    def test_the_terminal_draws_two_rows_of_modules_in_each_line(self):
        code = QrCode("Haylen Runner")
        lines = code.lines(False)
        self.assertEqual(len(lines), (code.size + 2 * QrCode.QUIET_ZONE + 1) // 2)
        self.assertEqual(lines[0], "█" * (code.size + 2 * QrCode.QUIET_ZONE))
        self.assertTrue(all(line.startswith("\x1b[30;107m") for line in code.lines(True)))


if __name__ == "__main__":
    unittest.main()
