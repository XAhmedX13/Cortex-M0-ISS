"""Negative CLI tests for the Thumb assembler."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[3]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

ASSEMBLER = PROJECT_ROOT / "tools" / "asm" / "asm.py"
NEGATIVE_DIR = Path(__file__).resolve().parent / "negative"


def expected_message(source: Path) -> str:
    """Read the expected diagnostic from the fixture's first error comment."""
    for line in source.read_text(encoding="utf-8").splitlines():
        text = line.strip()
        if text.startswith("@ error:"):
            return text.split("@ error:", 1)[1].strip()
    raise AssertionError(f"missing expected error comment: {source.name}")


class TestNegative(unittest.TestCase):
    """Check that required invalid programs fail without writing output."""

    def test_negative_sources(self) -> None:
        """Run every negative fixture through the command-line assembler."""
        sources = sorted(NEGATIVE_DIR.glob("*.s"))
        self.assertTrue(sources)
        with tempfile.TemporaryDirectory() as directory:
            for source in sources:
                with self.subTest(source=source.name):
                    output = Path(directory) / f"{source.stem}.dump"
                    result = subprocess.run(
                        [
                            sys.executable,
                            "-B",
                            str(ASSEMBLER),
                            str(source),
                            "-o",
                            str(output),
                        ],
                        capture_output=True,
                        text=True,
                    )
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn(f"error: {expected_message(source)}", result.stderr)
                    self.assertFalse(output.exists())


if __name__ == "__main__":
    unittest.main()
