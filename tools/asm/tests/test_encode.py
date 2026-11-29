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

M3_CASES = [
    ("b target\n    nop\ntarget:\n    nop", [0xE000, 0xBF00, 0xBF00]),
    ("target:\n    nop\n    b target", [0xBF00, 0xE7FD]),
    ("beq target\n    nop\ntarget:\n    nop", [0xD000, 0xBF00, 0xBF00]),
    ("bhs target\n    nop\ntarget:\n    nop", [0xD200, 0xBF00, 0xBF00]),
    ("blo target\n    nop\ntarget:\n    nop", [0xD300, 0xBF00, 0xBF00]),
    ("bne 1f\n    nop\n1:\n    nop", [0xD100, 0xBF00, 0xBF00]),
    ("1:\n    nop\n    bcc 1b", [0xBF00, 0xD3FD]),
    ("bl target\n    nop\ntarget:\n    nop", [0xF000, 0xF801, 0xBF00, 0xBF00]),
    ("push {r4, lr}", [0xB510]),
    ("pop {r4, pc}", [0xBD10]),
    ("push {r4-r7, lr}", [0xB5F0]),
    ("pop {r4-r7, pc}", [0xBDF0]),
]

M3_ERRORS = [
    ("b", "wrong operand count"),
    ("b missing", "undefined symbol: missing"),
    (
        "beq target\n    .space 512\ntarget:\n    nop",
        "branch target out of range: offset 510 (range -256..254)",
    ),
    ("b target\n    .byte 0\ntarget:\n    nop", "odd branch target: 259"),
    ("push {}", "empty register list"),
    ("push {r0-r7, pc}", "register not allowed in push list: pc"),
    ("pop {r0-r7, lr}", "register not allowed in pop list: lr"),
]

M4_CASES = [
    ("ldr r0, [pc, #36]", [0x4809]),
    (
        "ldr r0, target\n    .space 10\ntarget:\n    .word 0",
        [0x4802, 0x0000, 0x0000, 0x0000, 0x0000, 0x0000, 0x0000, 0x0000],
    ),
    (
        "ldr r0, =1\n    ldr r1, =1\n    .ltorg",
        [0x4800, 0x4900, 0x0001, 0x0000],
    ),
    (
        "ldr r0, =1\n    ldr r1, =2\n    .ltorg",
        [0x4800, 0x4901, 0x0001, 0x0000, 0x0002, 0x0000],
    ),
]

M4_ERRORS = [
    ("ldr r8, [pc, #0]", "high register where low is required: r8"),
    ("ldr r0, [pc, #3]", "pc-relative load out of range: offset 3 (range 0..1020)"),
    (
        "ldr r0, =1\n    .space 1400\n    .ltorg",
        "literal pool out of range: add .ltorg after this function",
    ),
]

M5A_CASES = [
    ("ands r0, r1", 0x4008),
    ("ands r0, r0, r1", 0x4008),
    ("eors r0, r1", 0x4048),
    ("orrs r0, r1", 0x4308),
    ("bics r0, r1", 0x4388),
    ("lsls r0, r1", 0x4088),
    ("lsls r0, r0, r1", 0x4088),
    ("lsrs r0, r1", 0x40C8),
    ("asrs r0, r1", 0x4108),
    ("rors r0, r1", 0x41C8),
    ("adcs r0, r1", 0x4148),
    ("sbcs r0, r1", 0x4188),
    ("tst r0, r1", 0x4208),
    ("cmn r0, r1", 0x42C8),
    ("muls r0, r4, r0", 0x4360),
    ("muls r0, r4", 0x4360),
    ("mvns r0, r1", 0x43C8),
    ("rsbs r0, r1, #0", 0x4248),
    ("negs r0, r1", 0x4248),
    ("sxth r0, r1", 0xB208),
    ("sxtb r0, r1", 0xB248),
    ("uxth r0, r1", 0xB288),
    ("uxtb r0, r1", 0xB2C8),
    ("rev r0, r1", 0xBA08),
]

M5A_ERRORS = [
    ("bic r0, r1", "use 'bics' (ARMv6-M data-processing instructions set flags)"),
    ("rsbs r0, r1, #1", "rsbs immediate must be zero"),
    ("lsls r8, r0", "high register where low is required: r8"),
    ("muls r0, r1, r2", "destination must equal a source register"),
    ("cmn r0, r1, r2", "wrong operand count"),
    ("sxth r8, r0", "high register where low is required: r8"),
]

M5B_CASES = [
    ("ldr r0, [r1, r2]", 0x5888),
    ("str r0, [r1, r2]", 0x5088),
    ("ldrh r0, [r1, r2]", 0x5A88),
    ("strh r0, [r1, r2]", 0x5288),
    ("ldrb r0, [r1, r2]", 0x5C88),
    ("strb r0, [r1, r2]", 0x5488),
    ("ldrsb r0, [r1, r2]", 0x5688),
    ("ldrsh r0, [r1, r2]", 0x5E88),
    ("ldr r0, [r1]", 0x6808),
    ("ldr r0, [r1, #8]", 0x6888),
    ("str r0, [r1, #8]", 0x6088),
    ("ldrb r0, [r1, #3]", 0x78C8),
    ("strb r0, [r1, #3]", 0x70C8),
    ("ldrh r0, [r1, #4]", 0x8888),
    ("strh r0, [r1, #4]", 0x8088),
    ("ldr r0, [sp, #16]", 0x9804),
    ("str r0, [sp, #16]", 0x9004),
    ("adr r0, target\n    .space 6\ntarget:\n    nop", 0xA001),
    ("add r0, pc, #4", 0xA001),
    ("stm r1!, {r0, r1}", 0xC103),
    ("stm r1!, {r2-r4}", 0xC11C),
    ("ldm r0, {r0, r1}", 0xC803),
    ("ldm r1!, {r0, r2}", 0xC905),
    ("ldmia r1!, {r0, r2}", 0xC905),
]

M5B_ERRORS = [
    ("ldr r0, [r1, #3]", "immediate must be a multiple of 4: 3"),
    ("str r0, [r1, #128]", "immediate out of range: 128 (range 0..124)"),
    ("ldrsb r0, [r1, #0]", "only register offset exists"),
    ("ldrsh r0, [r1]", "only register offset exists"),
    ("ldr r0, [sp, r1]", "unsupported memory operand"),
    ("str r0, [pc, #0]", "unsupported memory operand"),
    ("stm r1, {r0, r1}", "stm write-back required: use Rn!"),
    ("ldm r1!, {r0, r1}", "ldm write-back forbidden when Rn is in the list"),
    ("ldm r1, {r0, r2}", "ldm write-back required when Rn is not in the list"),
    ("ldr r8, [r1]", "high register where low is required: r8"),
]


def assemble(source: str):
    """Run the real pipeline over one or more source lines in memory."""
    errors = ErrorCollector()
    assembler = Assembler("test.s", errors, {".text": 0x100})
    assembler.source_lines = {
        number: text
        for number, text in enumerate(source.strip("\n").splitlines(), 1)
    }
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


def halfwords(assembler: Assembler):
    """Read the text section as a list of little-endian halfwords."""
    data = assembler.sections[".text"].data
    return [int.from_bytes(data[i : i + 2], "little") for i in range(0, len(data), 2)]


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

    def test_m3_instruction_table(self) -> None:
        """Check M3 branches, BL, and stack encodings against expected bytes."""
        for source, expected in M3_CASES:
            with self.subTest(source=source):
                assembler, errors = assemble(source)
                self.assertFalse(errors.has_errors(), messages(errors))
                self.assertEqual(halfwords(assembler), expected)

    def test_m3_errors(self) -> None:
        """Check branch range, undefined label, and register-list diagnostics."""
        for source, expected in M3_ERRORS:
            with self.subTest(source=source):
                _, errors = assemble(source)
                self.assertTrue(errors.has_errors())
                self.assertIn(expected, messages(errors))

    def test_m4_instruction_table(self) -> None:
        """Check pc-relative ldr forms and literal-pool de-duplication."""
        for source, expected in M4_CASES:
            with self.subTest(source=source):
                assembler, errors = assemble(source)
                self.assertFalse(errors.has_errors(), messages(errors))
                self.assertEqual(halfwords(assembler), expected)

    def test_m4_errors(self) -> None:
        """Check pc-relative range, form, and register diagnostics."""
        for source, expected in M4_ERRORS:
            with self.subTest(source=source):
                _, errors = assemble(source)
                self.assertTrue(errors.has_errors())
                self.assertIn(expected, messages(errors))

    def test_m5a_instruction_table(self) -> None:
        """Check M5 register data-processing and misc instruction encodings."""
        for source, expected in M5A_CASES:
            with self.subTest(source=source):
                assembler, errors = assemble(source)
                self.assertFalse(errors.has_errors(), messages(errors))
                self.assertEqual(first_halfword(assembler), expected)
                self.assertEqual(len(assembler.sections[".text"].data), 2)

    def test_m5a_errors(self) -> None:
        """Check M5 register-op operand and register diagnostics."""
        for source, expected in M5A_ERRORS:
            with self.subTest(source=source):
                _, errors = assemble(source)
                self.assertTrue(errors.has_errors())
                self.assertIn(expected, messages(errors))

    def test_m5b_instruction_table(self) -> None:
        """Check M5 loads, stores, adr, and multiple-transfer encodings."""
        for source, expected in M5B_CASES:
            with self.subTest(source=source):
                assembler, errors = assemble(source)
                self.assertFalse(errors.has_errors(), messages(errors))
                self.assertEqual(first_halfword(assembler), expected)

    def test_m5b_errors(self) -> None:
        """Check M5 memory-form and write-back diagnostics."""
        for source, expected in M5B_ERRORS:
            with self.subTest(source=source):
                _, errors = assemble(source)
                self.assertTrue(errors.has_errors())
                self.assertIn(expected, messages(errors))


if __name__ == "__main__":
    unittest.main()
