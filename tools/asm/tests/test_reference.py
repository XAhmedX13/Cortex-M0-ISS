"""Golden/reference tests for the Thumb assembler."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[3]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

ASSEMBLER = PROJECT_ROOT / "tools" / "asm" / "asm.py"
GOLDEN_DIR = Path(__file__).resolve().parent / "golden"


class TestReference(unittest.TestCase):
    """Golden tests for the factorial source."""

    def test_factorial_golden(self) -> None:
        """Assemble the factorial fixture and compare its dump byte-for-byte."""
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "factorial.dump"
            result = subprocess.run(
                [
                    sys.executable,
                    "-B",
                    str(ASSEMBLER),
                    str(GOLDEN_DIR / "factorial.s"),
                    "-o",
                    str(output),
                ],
                capture_output=True,
                text=True,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            expected = (GOLDEN_DIR / "factorial.dump").read_text(encoding="utf-8")
            self.assertEqual(output.read_text(encoding="utf-8"), expected)


if __name__ == "__main__":
    unittest.main()
