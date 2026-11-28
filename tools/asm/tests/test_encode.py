"""Table-driven encoding tests for the Thumb assembler."""

import sys
import unittest
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[3]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

from tools.asm import directives, encode
from tools.asm.errors import ErrorCollector
from tools.asm.lexer import parse_line
from tools.asm.layout import Assembler

M2_CASES = [
    ("movs r0, #42", 0x202A),
    ("movs r0, #10", 0x200A),
    ("movs r4, r0", 0x0004),
    ("movs r0, r1", 0x0008),
    ("adds r0, r1, r2", 0x1888),
    ("adds r0, r1", 0x1840),
    ("adds r0, r1, #7", 0x1DC8),
    ("adds r0, #200", 0x30C8),
    ("adds r0, r0, #200", 0x30C8),
    ("subs r0, #1", 0x3801),
    ("subs r0, r1, #3", 0x1EC8),
    ("cmp r0, #1", 0x2801),
    ("cmp r0, r1", 0x4288),
    ("cmp r8, r0", 0x4580),
    ("lsls r0, r1, #2", 0x0088),
    ("lsrs r0, r1, #32", 0x0808),
    ("asrs r0, r1, #1", 0x1048),
    ("mov r8, r0", 0x4680),
    ("mov sp, r0", 0x4685),
    ("add r0, sp", 0x4468),
    ("add sp, r1", 0x448D),
    ("add r0, sp, #16", 0xA804),
    ("add r0, pc, #16", 0xA004),
    ("add sp, sp, #16", 0xB004),
    ("sub sp, #16", 0xB084),
    ("sub sp, sp, #16", 0xB084),
    ("bx lr", 0x4770),
    ("blx r3", 0x4798),
    ("svc #0x11", 0xDF11),
    ("svc 17", 0xDF11),
    ("nop", 0xBF00),
]

M2_ERRORS = [
    ("movs r0, #256", "immediate out of range: 256 (range 0..255)"),
    ("adds r0, r1, #8", "immediate out of range: 8 (range 0..7)"),
    ("mov r0, #5", "use movs"),
    ("and r0, r1", "use 'ands' (ARMv6-M data-processing instructions set flags)"),
    ("wfi", "instruction not in the course subset"),
    ("nop r0", "wrong operand count"),
    ("movs r8, #1", "high register where low is required: r8"),
]


def assemble(source: str):
    """Run the real pipeline over one source line in memory."""
    errors = ErrorCollector()
    assembler = Assembler("test.s", errors, {".text": 0x100})
    assembler.source_lines = {1: source}
    lines = []
    for number, text in assembler.source_lines.items():
        line = parse_line(number, text, "test.s", errors)
        if line is not None:
            lines.append(line)
    assembler.set_directive_handler(directives.handle)
    assembler.set_item_writer(encode.write_item)
    assembler.process_lines(lines)
    assembler.assign_section_bases()
    assembler.fill_bytes()
    return assembler, errors


def first_halfword(assembler: Assembler) -> int:
    """Read the first encoded halfword from the text section."""
    data = assembler.sections[".text"].data
    return int.from_bytes(data[0:2], "little")


def messages(errors: ErrorCollector):
    """Return only the message text from collected errors."""
    return [error.message for error in errors.errors]


class TestEncode(unittest.TestCase):
    """Encoding tests for the milestone currently under development."""

    def test_m2_instruction_table(self) -> None:
        """Check every M2 encoding case against its expected halfword."""
        for source, expected in M2_CASES:
            with self.subTest(source=source):
                assembler, errors = assemble(source)
                self.assertFalse(errors.has_errors(), messages(errors))
                self.assertEqual(first_halfword(assembler), expected)
                self.assertEqual(len(assembler.sections[".text"].data), 2)

    def test_m2_errors(self) -> None:
        """Check the required M2 diagnostics and no-suffix guidance."""
        for source, expected in M2_ERRORS:
            with self.subTest(source=source):
                _, errors = assemble(source)
                self.assertTrue(errors.has_errors())
                self.assertIn(expected, messages(errors))


if __name__ == "__main__":
    unittest.main()
