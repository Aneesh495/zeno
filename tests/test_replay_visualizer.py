"""CLI regression tests for the binary replay timeline."""
import errno
import os
import pathlib
import struct
import subprocess
import sys
import tempfile
import unittest


SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "python/replay_visualizer.py"


def replay(*rows):
    """Encode the valid version-1 fixture using the writer's field widths."""
    magic = b"ZENO_REPLAY"
    data = struct.pack("<H", len(magic)) + magic
    data += struct.pack("<6i", 1, 1337, max(map(len, rows)), 60, len(rows), len(rows))
    for frame, inputs in enumerate(rows):
        data += struct.pack("<iiB", frame, 0, len(inputs))
        data += struct.pack(f"<{len(inputs)}i", *inputs)
    return data


class ReplayTimelineTests(unittest.TestCase):
    def inspect(self, *rows):
        with tempfile.TemporaryDirectory() as stage:
            path = pathlib.Path(stage) / "fixture.znr"
            path.write_bytes(replay(*rows))
            result = subprocess.run(
                [sys.executable, str(SCRIPT), str(path)],
                check=True, text=True, capture_output=True,
            )
        self.assertEqual(result.stderr, "")
        return result.stdout

    def test_malformed_telemetry_row_cannot_disappear_from_comparison(self):
        valid = "Tick 0 | Entities: 1 | Rollbacks: 0 | State Hash: 01020304\n"
        script = SCRIPT.with_name("zeno_analysis.py")
        for bad in ("Tick\t60 | Entities: 2 | Rollbacks: 0 | State Hash: invalid",
                    "Tick 60 | Entities: 2 | Rollbacks: 0",
                    "Tick broken | Entities: 2 | Rollbacks: 0"):
            with self.subTest(bad=bad), tempfile.TemporaryDirectory() as stage:
                actual, reference = pathlib.Path(stage, "actual.log"), pathlib.Path(stage, "reference.log")
                actual.write_text(valid + bad + "\n")
                reference.write_text(valid)
                result = subprocess.run([sys.executable, str(script), str(actual), str(reference)],
                                        text=True, capture_output=True)
                self.assertEqual(result.returncode, 1, result.stdout)
                self.assertIn("actual.log:2: malformed checkpoint", result.stderr)

    def test_replay_requires_exact_magic_version_and_end_of_stream(self):
        valid = replay((1, 2))
        magic = b"ZENO_REPLAY"
        malformed = struct.pack("<H", len(magic) + 1) + magic + b"\xff" + valid[2 + len(magic):]
        future = bytearray(valid)
        struct.pack_into("<i", future, 2 + len(magic), 2)
        for data, diagnostic in ((malformed, "Invalid replay magic"),
                                 (future, "Unsupported replay version"),
                                 (valid + b"extra", "Trailing bytes")):
            with self.subTest(diagnostic=diagnostic), tempfile.TemporaryDirectory() as stage:
                path = pathlib.Path(stage) / "invalid.znr"
                path.write_bytes(data)
                result = subprocess.run([sys.executable, str(SCRIPT), str(path)],
                                        text=True, capture_output=True)
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stdout, "")
                self.assertIn(diagnostic, result.stderr)
        self.assertIn("0x0001", self.inspect((1, 2)))

    def test_truncated_recording_reports_an_error_without_a_traceback(self):
        valid = replay((1, 2), (3, 4))
        for size in (5, 25, 35, 41, len(valid) - 1):
            with self.subTest(size=size), tempfile.TemporaryDirectory() as stage:
                path = pathlib.Path(stage) / "interrupted.znr"
                path.write_bytes(valid[:size])
                result = subprocess.run(
                    [sys.executable, str(SCRIPT), str(path)],
                    text=True, capture_output=True,
                )
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stdout, "")
                self.assertIn("Incomplete replay", result.stderr)
                self.assertNotIn("Traceback", result.stderr)

    def test_declared_counts_must_match_serialized_frames(self):
        valid = replay((1, 2), (3, 4))
        offset = 2 + len(b"ZENO_REPLAY") + 4 * 4
        for declared, stored in ((2, 0), (2, -1), (-1, -1), (3, 2)):
            with self.subTest(declared=declared, stored=stored), tempfile.TemporaryDirectory() as stage:
                path = pathlib.Path(stage) / "counts.znr"
                data = bytearray(valid)
                struct.pack_into("<ii", data, offset, declared, stored)
                path.write_bytes(data)
                result = subprocess.run(
                    [sys.executable, str(SCRIPT), str(path)],
                    text=True, capture_output=True,
                )
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stdout, "")
                self.assertIn("Invalid replay frame counts", result.stderr)

    def test_invalid_header_and_oversized_player_record_are_rejected(self):
        for field, value, diagnostic in ((2, 0, "Invalid player count"),
                                         (2, 256, "Invalid player count"),
                                         (3, 0, "Invalid tick rate"),
                                         (3, -60, "Invalid tick rate"),
                                         (2, 1, "Frame input count exceeds player count")):
            with self.subTest(field=field, value=value), tempfile.TemporaryDirectory() as stage:
                data = bytearray(replay((1, 2)))
                struct.pack_into("<i", data, 2 + len(b"ZENO_REPLAY") + field * 4, value)
                path = pathlib.Path(stage, "invalid.znr")
                path.write_bytes(data)
                result = subprocess.run([sys.executable, str(SCRIPT), str(path)],
                                        capture_output=True, text=True)
                self.assertEqual(result.returncode, 1, result.stdout)
                self.assertEqual(result.stdout, "")
                self.assertIn(diagnostic, result.stderr)

    def test_unreadable_replay_has_one_actionable_diagnostic(self):
        with tempfile.TemporaryDirectory() as stage:
            path = pathlib.Path(stage) / "missing.znr"
            for supplied, code in ((path, errno.ENOENT), (path.parent, errno.EISDIR)):
                reason = os.strerror(code)
                with self.subTest(path=supplied):
                    result = subprocess.run(
                        [sys.executable, str(SCRIPT), str(supplied)],
                        text=True, capture_output=True,
                    )
                    self.assertEqual(result.returncode, 1)
                    self.assertEqual(result.stdout, "")
                    self.assertEqual(len(result.stderr.splitlines()), 1)
                    self.assertIn("Cannot read replay", result.stderr)
                    self.assertIn(str(supplied), result.stderr)
                    self.assertIn(reason, result.stderr)

    def test_multiplayer_timeline_includes_extra_input_with_frame(self):
        report = self.inspect((1, 2, 0x100, 0x200), (3, 4, 0x101, 0x201))
        self.assertIn("Player Count   : 4", report)
        self.assertIn("Frame 0 additional inputs: Player 2=0x0100, Player 3=0x0200", report)
        self.assertIn("Frame 1 additional inputs: Player 2=0x0101, Player 3=0x0201", report)

    def test_two_player_timeline_retains_the_existing_columns(self):
        report = self.inspect((1, 2))
        self.assertIn("Player 0 Input", report)
        self.assertIn("Player 1 Input", report)
        self.assertIn("0x0001", report)
        self.assertIn("0x0002", report)
        self.assertNotIn("additional inputs:", report)

    def test_button_masks_with_the_top_bit_are_shown_as_unsigned_hex(self):
        report = self.inspect((-2147483648, -1, -2147483647))
        self.assertIn("0x80000000", report)
        self.assertIn("0xFFFFFFFF", report)
        self.assertIn("Player 2=0x80000001", report)
        self.assertNotIn("0x-", report)

    def test_additional_inputs_respect_the_same_preview_limit(self):
        report = self.inspect(*([(1, 2, 3)] * 21))
        self.assertIn("Frame 19 additional inputs: Player 2=0x0003", report)
        self.assertNotIn("Frame 20 additional inputs:", report)
        self.assertIn("1 additional frames truncated", report)


if __name__ == "__main__":
    unittest.main()
