"""Instruction encoding dispatch for the Thumb assembler."""

from typing import Callable, Dict, List, Optional, Tuple

from tools.asm.directives import write_item as write_data_item
from tools.asm.errors import ErrorCollector
from tools.asm.expr import evaluate
from tools.asm.layout import Assembler, Item, base_mnemonic

REGISTERS = {
    "r0": 0,
    "r1": 1,
    "r2": 2,
    "r3": 3,
    "r4": 4,
    "r5": 5,
    "r6": 6,
    "r7": 7,
    "r8": 8,
    "r9": 9,
    "sb": 9,
    "r10": 10,
    "sl": 10,
    "r11": 11,
    "fp": 11,
    "ip": 12,
    "r12": 12,
    "sp": 13,
    "r13": 13,
    "lr": 14,
    "r14": 14,
    "pc": 15,
    "r15": 15,
}

MISSING_SUFFIX = {
    "and": "ands",
    "orr": "orrs",
    "eor": "eors",
    "lsl": "lsls",
    "lsr": "lsrs",
    "asr": "asrs",
    "ror": "rors",
    "adc": "adcs",
    "sbc": "sbcs",
    "rsb": "rsbs",
    "neg": "negs",
    "mul": "muls",
    "mvn": "mvns",
    "bic": "bics",
}

EXCLUDED_INSTRUCTIONS = {
    "bkpt",
    "cpsid",
    "cpsie",
    "mrs",
    "msr",
    "dmb",
    "dsb",
    "isb",
    "wfi",
    "wfe",
    "sev",
    "yield",
    "udf",
    "rev16",
    "revsh",
}

CONDITIONS = {
    "beq": 0,
    "bne": 1,
    "bcs": 2,
    "bhs": 2,
    "bcc": 3,
    "blo": 3,
    "bmi": 4,
    "bpl": 5,
    "bvs": 6,
    "bvc": 7,
    "bhi": 8,
    "bls": 9,
    "bge": 10,
    "blt": 11,
    "bgt": 12,
    "ble": 13,
}

DATA_PROCESSING_OPS = {
    "ands": (0, True),
    "eors": (1, True),
    "lsls": (2, False),
    "lsrs": (3, False),
    "asrs": (4, False),
    "adcs": (5, True),
    "sbcs": (6, False),
    "rors": (7, False),
    "tst": (8, False),
    "cmn": (11, False),
    "orrs": (12, True),
    "muls": (13, True),
    "bics": (14, False),
    "mvns": (15, False),
}

REGISTER_TRANSFER_BASES = {
    "str": 0x5000,
    "strh": 0x5200,
    "strb": 0x5400,
    "ldrsb": 0x5600,
    "ldr": 0x5800,
    "ldrh": 0x5A00,
    "ldrb": 0x5C00,
    "ldrsh": 0x5E00,
}

IMMEDIATE_TRANSFER_BASES = {
    "str": 0x6000,
    "ldr": 0x6800,
    "strb": 0x7000,
    "ldrb": 0x7800,
    "strh": 0x8000,
    "ldrh": 0x8800,
}

SP_TRANSFER_BASES = {"str": 0x9000, "ldr": 0x9800}
SIGNED_LOADS = {"ldrsb", "ldrsh"}

Handler = Callable[[Assembler, Item], None]


def _check_count(asm: Assembler, item: Item, allowed: Tuple[int, ...]) -> bool:
    """Report a wrong operand count and return whether the count is allowed."""
    if len(item.operands) not in allowed:
        asm.errors.add_error(asm.file, item.line, "wrong operand count")
        return False
    return True


def _parse_register(asm: Assembler, item: Item, text: str) -> Optional[int]:
    """Convert one register operand to its 4-bit number."""
    name = text.strip().lower()
    register = REGISTERS.get(name)
    if register is None:
        asm.errors.add_error(asm.file, item.line, f"unknown register: {text.strip()}")
        return None
    return register


def _registers(asm: Assembler, item: Item, count: int) -> Optional[List[int]]:
    """Parse an exact number of register operands."""
    if not _check_count(asm, item, (count,)):
        return None
    result: List[int] = []
    for operand in item.operands:
        register = _parse_register(asm, item, operand)
        if register is None:
            return None
        result.append(register)
    return result


def _is_immediate(text: str) -> bool:
    """Return True when operand text is a number or numeric expression."""
    token = text.strip()
    if token.startswith("#"):
        return True
    ignored = ErrorCollector()

    def reject_symbol(name: str) -> int:
        """Reject symbol-only text so registers are not mistaken for immediates."""
        ignored.add_error("", 0, f"symbol in immediate: {name}")
        return 0

    evaluate(token, 0, reject_symbol, "", 0, ignored)
    return not ignored.has_errors()


def _immediate_value(
    asm: Assembler, item: Item, text: str, require_hash: bool = True
) -> Optional[int]:
    """Evaluate one immediate operand with the current item's location counter."""
    token = text.strip()
    if require_hash and not token.startswith("#"):
        asm.errors.add_error(asm.file, item.line, "immediate must start with '#'")
        return None
    if token.startswith("#"):
        token = token[1:].strip()
    before = len(asm.errors.errors)
    dot = asm.sections[item.section].base + item.offset
    resolver = asm.symbols.make_resolver(item.line, asm.file, asm.errors, False)
    value = evaluate(token, dot, resolver, asm.file, item.line, asm.errors)
    if len(asm.errors.errors) > before:
        return None
    return value


def _check_range(asm: Assembler, item: Item, value: int, minimum: int, maximum: int) -> bool:
    """Check an immediate before masking it into an encoded field."""
    if value < minimum or value > maximum:
        asm.errors.add_error(
            asm.file,
            item.line,
            f"immediate out of range: {value} (range {minimum}..{maximum})",
        )
        return False
    return True


def _check_multiple(asm: Assembler, item: Item, value: int, multiple: int) -> bool:
    """Check that a scaled immediate is a valid multiple."""
    if value % multiple != 0:
        asm.errors.add_error(
            asm.file, item.line, f"immediate must be a multiple of {multiple}: {value}"
        )
        return False
    return True


def _require_low(asm: Assembler, item: Item, register: int, text: str) -> bool:
    """Require a low register (r0-r7) for the current encoding."""
    if register > 7:
        asm.errors.add_error(
            asm.file, item.line, f"high register where low is required: {text.strip()}"
        )
        return False
    return True


def _halfword(base: int, fields: int = 0) -> int:
    """Combine an instruction base with masked fields into one halfword."""
    return (base | fields) & 0xFFFF


def _write_halfword(asm: Assembler, item: Item, halfword: int) -> None:
    """Write one little-endian instruction halfword into its section."""
    section = asm.sections[item.section]
    section.data[item.offset : item.offset + 2] = bytes(
        [halfword & 0xFF, (halfword >> 8) & 0xFF]
    )


def _write_halfword_pair(asm: Assembler, item: Item, first: int, second: int) -> None:
    """Write two little-endian halfwords in memory order for a 32-bit item."""
    section = asm.sections[item.section]
    data = bytes(
        [first & 0xFF, (first >> 8) & 0xFF, second & 0xFF, (second >> 8) & 0xFF]
    )
    section.data[item.offset : item.offset + 4] = data


def _expression_value(
    asm: Assembler, item: Item, text: str, as_data: bool = False
) -> Optional[int]:
    """Evaluate one expression with the item's location counter and resolver."""
    before = len(asm.errors.errors)
    dot = asm.sections[item.section].base + item.offset
    resolver = asm.symbols.make_resolver(item.line, asm.file, asm.errors, as_data)
    value = evaluate(text, dot, resolver, asm.file, item.line, asm.errors)
    if len(asm.errors.errors) > before:
        return None
    return value


def _target_value(asm: Assembler, item: Item) -> Optional[int]:
    """Evaluate a branch target expression using the branch's even symbol address."""
    if not _check_count(asm, item, (1,)):
        return None
    return _expression_value(asm, item, item.operands[0])


def _branch_offset(
    asm: Assembler, item: Item, minimum: int, maximum: int
) -> Optional[int]:
    """Resolve a branch target and validate its pc-relative byte offset."""
    target = _target_value(asm, item)
    if target is None:
        return None
    if target % 2 != 0:
        asm.errors.add_error(asm.file, item.line, f"odd branch target: {target}")
        return None
    address = asm.sections[item.section].base + item.offset
    offset = target - (address + 4)
    if offset % 2 != 0:
        asm.errors.add_error(asm.file, item.line, f"odd branch offset: {offset}")
        return None
    if offset < minimum or offset > maximum:
        asm.errors.add_error(
            asm.file,
            item.line,
            f"branch target out of range: offset {offset} (range {minimum}..{maximum})",
        )
        return None
    return offset


def _encode_movs(asm: Assembler, item: Item) -> None:
    """Encode movs Rd, #imm8 or movs Rd, Rm as lsls Rd, Rm, #0."""
    if len(item.operands) == 2:
        if _is_immediate(item.operands[1]):
            rd = _parse_register(asm, item, item.operands[0])
            if rd is None or not _require_low(asm, item, rd, item.operands[0]):
                return
            imm = _immediate_value(asm, item, item.operands[1])
            if imm is None or not _check_range(asm, item, imm, 0, 255):
                return
            # Bits 10..8 hold the low destination register; bits 7..0 hold imm8.
            _write_halfword(asm, item, _halfword(0x2000, (rd << 8) | (imm & 0xFF)))
            return
        registers = _registers(asm, item, 2)
        if registers is None:
            return
        rd, rm = registers
        if not _require_low(asm, item, rd, item.operands[0]):
            return
        if not _require_low(asm, item, rm, item.operands[1]):
            return
        # Bits 5..3 hold Rm and bits 2..0 hold Rd for lsls with imm5 = 0.
        _write_halfword(asm, item, _halfword(0x0000, (rm << 3) | rd))
        return
    _check_count(asm, item, (2,))


def _encode_mov(asm: Assembler, item: Item) -> None:
    """Encode the high-register mov Rd, Rm form."""
    if not _check_count(asm, item, (2,)):
        return
    if _is_immediate(item.operands[1]):
        asm.errors.add_error(asm.file, item.line, "use movs")
        return
    registers = _registers(asm, item, 2)
    if registers is None:
        return
    rd, rm = registers
    # Bit 7 extends Rd with D, bits 6..3 hold Rm4, and bits 2..0 hold Rdn3.
    fields = (((rd >> 3) & 1) << 7) | ((rm & 0xF) << 3) | (rd & 7)
    _write_halfword(asm, item, _halfword(0x4600, fields))


def _encode_adds_subs(asm: Assembler, item: Item, subtract: bool) -> None:
    """Encode adds/subs register and immediate forms for low registers."""
    register_base = 0x1A00 if subtract else 0x1800
    imm3_base = 0x1E00 if subtract else 0x1C00
    imm8_base = 0x3800 if subtract else 0x3000
    operands = item.operands

    if len(operands) == 2:
        if _is_immediate(operands[1]):
            rd = _parse_register(asm, item, operands[0])
            if rd is None or not _require_low(asm, item, rd, operands[0]):
                return
            imm = _immediate_value(asm, item, operands[1])
            if imm is None or not _check_range(asm, item, imm, 0, 255):
                return
            # Bits 10..8 hold Rdn and bits 7..0 hold imm8.
            _write_halfword(asm, item, _halfword(imm8_base, (rd << 8) | (imm & 0xFF)))
            return
        registers = _registers(asm, item, 2)
        if registers is None:
            return
        rdn, rm = registers
        if not _require_low(asm, item, rdn, operands[0]):
            return
        if not _require_low(asm, item, rm, operands[1]):
            return
        # Bits 8..6 hold Rm, bits 5..3 hold Rn, and bits 2..0 hold Rd.
        fields = (rm << 6) | (rdn << 3) | rdn
        _write_halfword(asm, item, _halfword(register_base, fields))
        return

    if len(operands) == 3:
        if _is_immediate(operands[2]):
            rd = _parse_register(asm, item, operands[0])
            rn = _parse_register(asm, item, operands[1])
            if rd is None or rn is None:
                return
            if not _require_low(asm, item, rd, operands[0]):
                return
            if not _require_low(asm, item, rn, operands[1]):
                return
            imm = _immediate_value(asm, item, operands[2])
            if imm is None:
                return
            if rd == rn:
                if not _check_range(asm, item, imm, 0, 255):
                    return
                # Bits 10..8 hold Rdn and bits 7..0 hold imm8.
                fields = (rd << 8) | (imm & 0xFF)
                _write_halfword(asm, item, _halfword(imm8_base, fields))
                return
            if not _check_range(asm, item, imm, 0, 7):
                return
            # Bits 8..6 hold imm3, bits 5..3 hold Rn, and bits 2..0 hold Rd.
            fields = ((imm & 7) << 6) | (rn << 3) | rd
            _write_halfword(asm, item, _halfword(imm3_base, fields))
            return
        registers = _registers(asm, item, 3)
        if registers is None:
            return
        rd, rn, rm = registers
        for value, text in zip(registers, operands):
            if not _require_low(asm, item, value, text):
                return
        # Bits 8..6 hold Rm, bits 5..3 hold Rn, and bits 2..0 hold Rd.
        fields = (rm << 6) | (rn << 3) | rd
        _write_halfword(asm, item, _halfword(register_base, fields))
        return
    _check_count(asm, item, (2, 3))


def _encode_sp_adjust(asm: Assembler, item: Item, base: int, text: str) -> None:
    """Encode add sp, #imm or sub sp, #imm with a scaled 7-bit field."""
    imm = _immediate_value(asm, item, text)
    if imm is None or not _check_range(asm, item, imm, 0, 508):
        return
    if not _check_multiple(asm, item, imm, 4):
        return
    # Bits 6..0 hold imm7, which is the byte offset divided by four.
    _write_halfword(asm, item, _halfword(base, (imm // 4) & 0x7F))


def _encode_add(asm: Assembler, item: Item) -> None:
    """Encode add without an s suffix, including sp and pc forms."""
    operands = item.operands
    if len(operands) == 2:
        if _is_immediate(operands[1]):
            rd = _parse_register(asm, item, operands[0])
            if rd is None:
                return
            if rd == 13:
                _encode_sp_adjust(asm, item, 0xB000, operands[1])
            else:
                asm.errors.add_error(asm.file, item.line, "use adds")
            return
        registers = _registers(asm, item, 2)
        if registers is None:
            return
        rdn, rm = registers
        # Bit 7 extends Rdn with DN, bits 6..3 hold Rm4, and bits 2..0 hold Rdn3.
        fields = (((rdn >> 3) & 1) << 7) | ((rm & 0xF) << 3) | (rdn & 7)
        _write_halfword(asm, item, _halfword(0x4400, fields))
        return

    if len(operands) == 3:
        if _is_immediate(operands[2]):
            rd = _parse_register(asm, item, operands[0])
            base_register = _parse_register(asm, item, operands[1])
            if rd is None or base_register is None:
                return
            if rd == 13 and base_register == 13:
                _encode_sp_adjust(asm, item, 0xB000, operands[2])
                return
            if base_register in (13, 15):
                if not _require_low(asm, item, rd, operands[0]):
                    return
                imm = _immediate_value(asm, item, operands[2])
                if imm is None or not _check_range(asm, item, imm, 0, 1020):
                    return
                if not _check_multiple(asm, item, imm, 4):
                    return
                encoding_base = 0xA800 if base_register == 13 else 0xA000
                # Bits 10..8 hold Rd and bits 7..0 hold the word offset imm8.
                _write_halfword(
                    asm, item, _halfword(encoding_base, (rd << 8) | ((imm // 4) & 0xFF))
                )
                return
            asm.errors.add_error(asm.file, item.line, "use adds")
            return

        registers = _registers(asm, item, 3)
        if registers is None:
            return
        rd, rn, rm = registers
        if rd == rn:
            source = rm
        elif rd == rm and rn == 13:
            source = rn
        else:
            asm.errors.add_error(
                asm.file,
                item.line,
                "add register operands require Rd == Rn or add rD, sp, rD",
            )
            return
        # Bit 7 extends Rdn with DN, bits 6..3 hold Rm4, and bits 2..0 hold Rdn3.
        fields = (((rd >> 3) & 1) << 7) | ((source & 0xF) << 3) | (rd & 7)
        _write_halfword(asm, item, _halfword(0x4400, fields))
        return
    _check_count(asm, item, (2, 3))


def _encode_adr(asm: Assembler, item: Item) -> None:
    """Encode adr Rd, label as a forward pc-relative word address."""
    if not _check_count(asm, item, (2,)):
        return
    rd = _parse_register(asm, item, item.operands[0])
    if rd is None or not _require_low(asm, item, rd, item.operands[0]):
        return
    target = _expression_value(asm, item, item.operands[1])
    if target is None:
        return
    address = asm.sections[item.section].base + item.offset
    aligned = (address + 4) & ~3
    offset = target - aligned
    if offset < 0 or offset > 1020 or offset % 4 != 0:
        asm.errors.add_error(
            asm.file,
            item.line,
            f"adr target out of range: offset {offset} (range 0..1020)",
        )
        return
    # Bits 10..8 hold Rd and bits 7..0 hold imm8 = offset/4.
    fields = (rd << 8) | ((offset // 4) & 0xFF)
    _write_halfword(asm, item, _halfword(0xA000, fields))


def _encode_sub(asm: Assembler, item: Item) -> None:
    """Encode sub without an s suffix; only sp forms are available."""
    operands = item.operands
    if len(operands) == 2:
        if _is_immediate(operands[1]):
            rd = _parse_register(asm, item, operands[0])
            if rd is None:
                return
            if rd == 13:
                _encode_sp_adjust(asm, item, 0xB080, operands[1])
            else:
                asm.errors.add_error(asm.file, item.line, "use subs")
            return
        asm.errors.add_error(asm.file, item.line, "use subs")
        return
    if len(operands) == 3:
        if _is_immediate(operands[2]):
            rd = _parse_register(asm, item, operands[0])
            rn = _parse_register(asm, item, operands[1])
            if rd is None or rn is None:
                return
            if rd == 13 and rn == 13:
                _encode_sp_adjust(asm, item, 0xB080, operands[2])
            else:
                asm.errors.add_error(asm.file, item.line, "use subs")
            return
        asm.errors.add_error(asm.file, item.line, "use subs")
        return
    _check_count(asm, item, (2, 3))


def _encode_cmp(asm: Assembler, item: Item) -> None:
    """Encode cmp with an immediate or two registers."""
    if not _check_count(asm, item, (2,)):
        return
    if _is_immediate(item.operands[1]):
        rn = _parse_register(asm, item, item.operands[0])
        if rn is None or not _require_low(asm, item, rn, item.operands[0]):
            return
        imm = _immediate_value(asm, item, item.operands[1])
        if imm is None or not _check_range(asm, item, imm, 0, 255):
            return
        # Bits 10..8 hold Rn and bits 7..0 hold imm8.
        _write_halfword(asm, item, _halfword(0x2800, (rn << 8) | (imm & 0xFF)))
        return
    registers = _registers(asm, item, 2)
    if registers is None:
        return
    rn, rm = registers
    if rn <= 7 and rm <= 7:
        # Bits 5..3 hold Rm and bits 2..0 hold Rn for the low-register form.
        _write_halfword(asm, item, _halfword(0x4280, (rm << 3) | rn))
        return
    # Bit 7 extends Rn with N, bits 6..3 hold Rm4, and bits 2..0 hold Rn3.
    fields = (((rn >> 3) & 1) << 7) | ((rm & 0xF) << 3) | (rn & 7)
    _write_halfword(asm, item, _halfword(0x4500, fields))


def _encode_shift(
    asm: Assembler, item: Item, base: int, one_based: bool, operation: int
) -> None:
    """Encode lsls, lsrs, or asrs with an immediate or register shift amount."""
    if len(item.operands) == 2 and not _is_immediate(item.operands[1]):
        _encode_data_processing(asm, item, operation, False, (2,))
        return
    if not _check_count(asm, item, (3,)):
        return
    if not _is_immediate(item.operands[2]):
        _encode_data_processing(asm, item, operation, False, (3,))
        return
    rd = _parse_register(asm, item, item.operands[0])
    rm = _parse_register(asm, item, item.operands[1])
    if rd is None or rm is None:
        return
    if not _require_low(asm, item, rd, item.operands[0]):
        return
    if not _require_low(asm, item, rm, item.operands[1]):
        return
    minimum = 1 if one_based else 0
    maximum = 32 if one_based else 31
    imm = _immediate_value(asm, item, item.operands[2])
    if imm is None or not _check_range(asm, item, imm, minimum, maximum):
        return
    # Bits 10..6 hold imm5, bits 5..3 hold Rm, and bits 2..0 hold Rd.
    fields = ((imm & 0x1F) << 6) | (rm << 3) | rd
    _write_halfword(asm, item, _halfword(base, fields))


def _encode_data_processing(
    asm: Assembler,
    item: Item,
    operation: int,
    commutative: bool,
    counts: Tuple[int, ...] = (2, 3),
) -> None:
    """Encode a low-register data-processing instruction from the op table."""
    if not _check_count(asm, item, counts):
        return
    registers = _registers(asm, item, len(item.operands))
    if registers is None:
        return
    for value, text in zip(registers, item.operands):
        if not _require_low(asm, item, value, text):
            return
    if len(registers) == 2:
        rdn, source = registers
    else:
        rd, rn, rm = registers
        if rd == rn:
            rdn, source = rd, rm
        elif commutative and rd == rm:
            rdn, source = rd, rn
        else:
            asm.errors.add_error(
                asm.file, item.line, "destination must equal a source register"
            )
            return
    # Bits 9..6 hold op, bits 5..3 hold the source, and bits 2..0 hold Rdn.
    fields = (operation << 6) | ((source & 7) << 3) | (rdn & 7)
    _write_halfword(asm, item, _halfword(0x4000, fields))


def _encode_rsbs(asm: Assembler, item: Item) -> None:
    """Encode rsbs Rd, Rn, #0 or its negs Rd, Rm alias."""
    operands = item.operands
    if len(operands) == 3:
        rd = _parse_register(asm, item, operands[0])
        source_register = _parse_register(asm, item, operands[1])
        if rd is None or source_register is None:
            return
        if not _require_low(asm, item, rd, operands[0]):
            return
        if not _require_low(asm, item, source_register, operands[1]):
            return
        immediate = _immediate_value(asm, item, operands[2])
        if immediate is None:
            return
        if immediate != 0:
            asm.errors.add_error(asm.file, item.line, "rsbs immediate must be zero")
            return
        rd_value, source = rd, source_register
    elif len(operands) == 2:
        registers = _registers(asm, item, 2)
        if registers is None:
            return
        for value, text in zip(registers, operands):
            if not _require_low(asm, item, value, text):
                return
        rd_value, source = registers
    else:
        _check_count(asm, item, (2, 3))
        return
    # Bits 9..6 hold op 9, bits 5..3 hold Rn, and bits 2..0 hold Rd.
    fields = (9 << 6) | ((source & 7) << 3) | (rd_value & 7)
    _write_halfword(asm, item, _halfword(0x4000, fields))


def _encode_data_wrapper(asm: Assembler, item: Item, mnemonic: str) -> None:
    """Dispatch one mnemonic through the data-processing op table."""
    operation, commutative = DATA_PROCESSING_OPS[mnemonic]
    counts = (2,) if mnemonic in ("tst", "cmn", "mvns") else (2, 3)
    _encode_data_processing(asm, item, operation, commutative, counts)


def _encode_misc(asm: Assembler, item: Item, base: int) -> None:
    """Encode a two-register extends or reverse instruction."""
    if not _check_count(asm, item, (2,)):
        return
    registers = _registers(asm, item, 2)
    if registers is None:
        return
    for value, text in zip(registers, item.operands):
        if not _require_low(asm, item, value, text):
            return
    rd, rm = registers
    # Bits 5..3 hold Rm and bits 2..0 hold Rd.
    _write_halfword(asm, item, _halfword(base, ((rm & 7) << 3) | (rd & 7)))


def _encode_svc(asm: Assembler, item: Item) -> None:
    """Encode svc with an 8-bit immediate, with or without a leading #."""
    if not _check_count(asm, item, (1,)):
        return
    imm = _immediate_value(asm, item, item.operands[0], require_hash=False)
    if imm is None or not _check_range(asm, item, imm, 0, 255):
        return
    # Bits 7..0 hold the 8-bit service number.
    _write_halfword(asm, item, _halfword(0xDF00, imm & 0xFF))


def _encode_nop(asm: Assembler, item: Item) -> None:
    """Encode nop."""
    if not _check_count(asm, item, (0,)):
        return
    _write_halfword(asm, item, 0xBF00)


def _encode_bx_blx(asm: Assembler, item: Item, base: int) -> None:
    """Encode bx or blx with a 4-bit register number."""
    if not _check_count(asm, item, (1,)):
        return
    rm = _parse_register(asm, item, item.operands[0])
    if rm is None:
        return
    # Bits 6..3 hold the 4-bit Rm value.
    _write_halfword(asm, item, _halfword(base, (rm & 0xF) << 3))


def _encode_conditional(asm: Assembler, item: Item, condition: int) -> None:
    """Encode b<cond> label with an 8-bit signed word offset."""
    offset = _branch_offset(asm, item, -256, 254)
    if offset is None:
        return
    # Bits 11..8 hold cond and bits 7..0 hold imm8, the offset divided by two.
    fields = (condition << 8) | ((offset >> 1) & 0xFF)
    _write_halfword(asm, item, _halfword(0xD000, fields))


def _encode_b(asm: Assembler, item: Item) -> None:
    """Encode unconditional b label with an 11-bit signed word offset."""
    offset = _branch_offset(asm, item, -2048, 2046)
    if offset is None:
        return
    # Bits 10..0 hold imm11, the offset divided by two.
    _write_halfword(asm, item, _halfword(0xE000, (offset >> 1) & 0x7FF))


def _encode_bl(asm: Assembler, item: Item) -> None:
    """Encode bl label with the ARMv6-M split immediate and inverted J bits."""
    offset = _branch_offset(asm, item, -16777216, 16777214)
    if offset is None:
        return
    off25 = offset & 0x1FFFFFF
    s_bit = (off25 >> 24) & 1
    i1 = (off25 >> 23) & 1
    i2 = (off25 >> 22) & 1
    imm10 = (off25 >> 12) & 0x3FF
    imm11 = (off25 >> 1) & 0x7FF
    j1 = 1 ^ (i1 ^ s_bit)
    j2 = 1 ^ (i2 ^ s_bit)
    # First halfword: bit 10 is S and bits 9..0 are imm10.
    first = _halfword(0xF000, (s_bit << 10) | imm10)
    # Second halfword: bits 13 and 11 are J1/J2, bits 10..0 are imm11.
    second = _halfword(0xD000, (j1 << 13) | (j2 << 11) | imm11)
    _write_halfword_pair(asm, item, first, second)


def _pc_load_offset(
    asm: Assembler, item: Item, target: int, literal: bool
) -> Optional[int]:
    """Validate a forward pc-relative word load offset from Align(addr + 4, 4)."""
    address = asm.sections[item.section].base + item.offset
    aligned = (address + 4) & ~3
    offset = target - aligned
    if offset < 0 or offset > 1020 or offset % 4 != 0:
        if literal:
            message = "literal pool out of range: add .ltorg after this function"
        else:
            message = f"pc-relative load out of range: offset {offset} (range 0..1020)"
        asm.errors.add_error(asm.file, item.line, message)
        return None
    return offset


def _parse_memory_operand(
    asm: Assembler, item: Item, text: str
) -> Optional[Tuple[int, str, int, str]]:
    """Parse [Rn], [Rn, #imm], or [Rn, Rm] into base, offset kind, value, and text."""
    token = text.strip()
    if not token.startswith("[") or not token.endswith("]"):
        asm.errors.add_error(asm.file, item.line, "unsupported memory operand")
        return None
    parts = [part.strip() for part in token[1:-1].split(",")]
    if len(parts) not in (1, 2):
        asm.errors.add_error(asm.file, item.line, "unsupported memory operand")
        return None
    base = _parse_register(asm, item, parts[0])
    if base is None:
        return None
    if len(parts) == 1:
        return base, "imm", 0, ""
    offset_text = parts[1]
    if offset_text.startswith("#"):
        immediate = _immediate_value(asm, item, offset_text)
        if immediate is None:
            return None
        return base, "imm", immediate, offset_text
    offset_register = _parse_register(asm, item, offset_text)
    if offset_register is None:
        return None
    return base, "reg", offset_register, offset_text


def _encode_load_store(
    asm: Assembler,
    item: Item,
    mnemonic: str,
    parsed: Optional[Tuple[int, str, int, str]] = None,
) -> None:
    """Encode a low-register or sp-based load/store with a parsed memory operand."""
    if not _check_count(asm, item, (2,)):
        return
    rt = _parse_register(asm, item, item.operands[0])
    if rt is None or not _require_low(asm, item, rt, item.operands[0]):
        return
    if parsed is None:
        parsed = _parse_memory_operand(asm, item, item.operands[1])
    if parsed is None:
        return
    base, offset_kind, offset_value, offset_text = parsed
    if base == 15:
        asm.errors.add_error(asm.file, item.line, "unsupported memory operand")
        return
    if base == 13:
        if mnemonic not in SP_TRANSFER_BASES or offset_kind != "imm":
            asm.errors.add_error(asm.file, item.line, "unsupported memory operand")
            return
        if not _check_range(asm, item, offset_value, 0, 1020):
            return
        if not _check_multiple(asm, item, offset_value, 4):
            return
        fields = (rt << 8) | ((offset_value // 4) & 0xFF)
        _write_halfword(asm, item, _halfword(SP_TRANSFER_BASES[mnemonic], fields))
        return
    if not _require_low(asm, item, base, item.operands[1]):
        return
    if offset_kind == "reg":
        if not _require_low(asm, item, offset_value, offset_text):
            return
        # Bits 8..6 hold Rm, bits 5..3 hold Rn, and bits 2..0 hold Rt.
        fields = ((offset_value & 7) << 6) | ((base & 7) << 3) | (rt & 7)
        _write_halfword(asm, item, _halfword(REGISTER_TRANSFER_BASES[mnemonic], fields))
        return
    if mnemonic in SIGNED_LOADS:
        asm.errors.add_error(asm.file, item.line, "only register offset exists")
        return
    if mnemonic in ("strb", "ldrb"):
        maximum, scale = 31, 1
    elif mnemonic in ("strh", "ldrh"):
        maximum, scale = 62, 2
    else:
        maximum, scale = 124, 4
    if not _check_range(asm, item, offset_value, 0, maximum):
        return
    if not _check_multiple(asm, item, offset_value, scale):
        return
    # Bits 8..6 hold the scaled imm5, bits 5..3 hold Rn, and bits 2..0 hold Rt.
    fields = ((offset_value // scale) << 6) | ((base & 7) << 3) | (rt & 7)
    _write_halfword(asm, item, _halfword(IMMEDIATE_TRANSFER_BASES[mnemonic], fields))


def _encode_ldr(asm: Assembler, item: Item) -> None:
    """Encode ldr Rt, =expr; ldr Rt, label; or any ldr memory form."""
    if not _check_count(asm, item, (2,)):
        return
    rt = _parse_register(asm, item, item.operands[0])
    if rt is None or not _require_low(asm, item, rt, item.operands[0]):
        return
    operand = item.operands[1].strip()
    literal = operand.startswith("=")
    if literal:
        if item.pool_key not in asm.pool_offsets:
            asm.errors.add_error(
                asm.file, item.line, "literal pool out of range: add .ltorg after this function"
            )
            return
        target = asm.sections[item.section].base + asm.pool_offsets[item.pool_key]
    elif operand.startswith("["):
        parsed = _parse_memory_operand(asm, item, operand)
        if parsed is None:
            return
        base, offset_kind, offset_value, _ = parsed
        if base != 15:
            _encode_load_store(asm, item, "ldr", parsed)
            return
        if offset_kind != "imm":
            asm.errors.add_error(asm.file, item.line, "unsupported ldr form")
            return
        address = asm.sections[item.section].base + item.offset
        target = ((address + 4) & ~3) + offset_value
    else:
        target = _expression_value(asm, item, operand)
        if target is None:
            return
    offset = _pc_load_offset(asm, item, target, literal)
    if offset is None:
        return
    # Bits 10..8 hold the low destination register; bits 7..0 hold imm8 = offset/4.
    fields = (rt << 8) | ((offset // 4) & 0xFF)
    _write_halfword(asm, item, _halfword(0x4800, fields))


def _encode_other_load_store(asm: Assembler, item: Item, mnemonic: str) -> None:
    """Encode str, strh, strb, and the non-pc ldr/str variants."""
    _encode_load_store(asm, item, mnemonic)


def _encode_str(asm: Assembler, item: Item) -> None:
    """Encode str with register or immediate offsets."""
    _encode_other_load_store(asm, item, "str")


def _encode_strh(asm: Assembler, item: Item) -> None:
    """Encode strh with register or immediate offsets."""
    _encode_other_load_store(asm, item, "strh")


def _encode_strb(asm: Assembler, item: Item) -> None:
    """Encode strb with register or immediate offsets."""
    _encode_other_load_store(asm, item, "strb")


def _encode_ldrsb(asm: Assembler, item: Item) -> None:
    """Encode ldrsb with a register offset."""
    _encode_other_load_store(asm, item, "ldrsb")


def _encode_ldrh(asm: Assembler, item: Item) -> None:
    """Encode ldrh with register or immediate offsets."""
    _encode_other_load_store(asm, item, "ldrh")


def _encode_ldrb(asm: Assembler, item: Item) -> None:
    """Encode ldrb with register or immediate offsets."""
    _encode_other_load_store(asm, item, "ldrb")


def _encode_ldrsh(asm: Assembler, item: Item) -> None:
    """Encode ldrsh with a register offset."""
    _encode_other_load_store(asm, item, "ldrsh")


def _parse_register_list(
    asm: Assembler, item: Item, text: str, special_register: int, instruction: str
) -> Optional[Tuple[int, bool]]:
    """Parse a braced register list into a low-register mask and special flag."""
    token = text.strip()
    if not token.startswith("{") or not token.endswith("}"):
        asm.errors.add_error(asm.file, item.line, "invalid register list")
        return None
    body = token[1:-1].strip()
    if not body:
        asm.errors.add_error(asm.file, item.line, "empty register list")
        return None
    mask = 0
    special = False
    for entry in body.split(","):
        entry = entry.strip()
        if not entry:
            asm.errors.add_error(asm.file, item.line, "invalid register list")
            return None
        if "-" in entry:
            start_text, end_text = entry.split("-", 1)
            start = _parse_register(asm, item, start_text)
            end = _parse_register(asm, item, end_text)
            if start is None or end is None:
                return None
            if not _require_low(asm, item, start, start_text):
                return None
            if not _require_low(asm, item, end, end_text):
                return None
            if start > end:
                asm.errors.add_error(asm.file, item.line, "invalid register range")
                return None
            for register in range(start, end + 1):
                mask |= 1 << register
            continue
        register = _parse_register(asm, item, entry)
        if register is None:
            return None
        if register <= 7:
            mask |= 1 << register
        elif register == special_register:
            special = True
        else:
            asm.errors.add_error(
                asm.file, item.line, f"register not allowed in {instruction} list: {entry}"
            )
            return None
    return mask, special


def _encode_push(asm: Assembler, item: Item) -> None:
    """Encode push with a low-register mask and optional lr."""
    parsed = _parse_register_list(asm, item, item.operands[0], 14, "push")
    if parsed is None:
        return
    mask, save_lr = parsed
    # Bit 8 is M for lr, and bits 7..0 are the r0-r7 register mask.
    fields = ((1 if save_lr else 0) << 8) | (mask & 0xFF)
    _write_halfword(asm, item, _halfword(0xB400, fields))


def _encode_pop(asm: Assembler, item: Item) -> None:
    """Encode pop with a low-register mask and optional pc."""
    parsed = _parse_register_list(asm, item, item.operands[0], 15, "pop")
    if parsed is None:
        return
    mask, load_pc = parsed
    # Bit 8 is P for pc, and bits 7..0 are the r0-r7 register mask.
    fields = ((1 if load_pc else 0) << 8) | (mask & 0xFF)
    _write_halfword(asm, item, _halfword(0xBC00, fields))


def _encode_load_store_multiple(asm: Assembler, item: Item, base: int, load: bool) -> None:
    """Encode ldm/stm with the required register-list write-back behaviour."""
    if not _check_count(asm, item, (2,)):
        return
    instruction = "ldm" if load else "stm"
    base_text = item.operands[0].strip()
    writeback = base_text.endswith("!")
    if writeback:
        base_text = base_text[:-1].strip()
    rn = _parse_register(asm, item, base_text)
    if rn is None or not _require_low(asm, item, rn, base_text):
        return
    parsed = _parse_register_list(asm, item, item.operands[1], -1, instruction)
    if parsed is None:
        return
    mask, _ = parsed
    base_in_list = bool(mask & (1 << rn))
    if load:
        if base_in_list and writeback:
            asm.errors.add_error(
                asm.file, item.line, "ldm write-back forbidden when Rn is in the list"
            )
            return
        if not base_in_list and not writeback:
            asm.errors.add_error(
                asm.file, item.line, "ldm write-back required when Rn is not in the list"
            )
            return
    elif not writeback:
        asm.errors.add_error(asm.file, item.line, "stm write-back required: use Rn!")
        return
    # Bits 10..8 hold Rn and bits 7..0 hold the low-register mask.
    fields = ((rn & 7) << 8) | (mask & 0xFF)
    _write_halfword(asm, item, _halfword(base, fields))


def _encode_stm(asm: Assembler, item: Item) -> None:
    """Encode stm Rn!, {list}."""
    _encode_load_store_multiple(asm, item, 0xC000, False)


def _encode_ldm(asm: Assembler, item: Item) -> None:
    """Encode ldm Rn!, {list}."""
    _encode_load_store_multiple(asm, item, 0xC800, True)


def _encode_lsls(asm: Assembler, item: Item) -> None:
    """Encode lsls with an immediate or register shift amount."""
    _encode_shift(asm, item, 0x0000, False, 2)


def _encode_lsrs(asm: Assembler, item: Item) -> None:
    """Encode lsrs with an immediate or register shift amount."""
    _encode_shift(asm, item, 0x0800, True, 3)


def _encode_asrs(asm: Assembler, item: Item) -> None:
    """Encode asrs with an immediate or register shift amount."""
    _encode_shift(asm, item, 0x1000, True, 4)


def _encode_adds(asm: Assembler, item: Item) -> None:
    """Encode adds."""
    _encode_adds_subs(asm, item, False)


def _encode_subs(asm: Assembler, item: Item) -> None:
    """Encode subs."""
    _encode_adds_subs(asm, item, True)


def _encode_bx(asm: Assembler, item: Item) -> None:
    """Encode bx."""
    _encode_bx_blx(asm, item, 0x4700)


def _encode_blx(asm: Assembler, item: Item) -> None:
    """Encode blx."""
    _encode_bx_blx(asm, item, 0x4780)


def _encode_ands(asm: Assembler, item: Item) -> None:
    """Encode ands."""
    _encode_data_wrapper(asm, item, "ands")


def _encode_eors(asm: Assembler, item: Item) -> None:
    """Encode eors."""
    _encode_data_wrapper(asm, item, "eors")


def _encode_rors(asm: Assembler, item: Item) -> None:
    """Encode rors."""
    _encode_data_wrapper(asm, item, "rors")


def _encode_adcs(asm: Assembler, item: Item) -> None:
    """Encode adcs."""
    _encode_data_wrapper(asm, item, "adcs")


def _encode_sbcs(asm: Assembler, item: Item) -> None:
    """Encode sbcs."""
    _encode_data_wrapper(asm, item, "sbcs")


def _encode_tst(asm: Assembler, item: Item) -> None:
    """Encode tst."""
    _encode_data_wrapper(asm, item, "tst")


def _encode_cmn(asm: Assembler, item: Item) -> None:
    """Encode cmn."""
    _encode_data_wrapper(asm, item, "cmn")


def _encode_orrs(asm: Assembler, item: Item) -> None:
    """Encode orrs."""
    _encode_data_wrapper(asm, item, "orrs")


def _encode_muls(asm: Assembler, item: Item) -> None:
    """Encode muls."""
    _encode_data_wrapper(asm, item, "muls")


def _encode_bics(asm: Assembler, item: Item) -> None:
    """Encode bics."""
    _encode_data_wrapper(asm, item, "bics")


def _encode_mvns(asm: Assembler, item: Item) -> None:
    """Encode mvns."""
    _encode_data_wrapper(asm, item, "mvns")


def _encode_negs(asm: Assembler, item: Item) -> None:
    """Encode negs as rsbs with a zero immediate."""
    _encode_rsbs(asm, item)


def _encode_sxth(asm: Assembler, item: Item) -> None:
    """Encode sxth."""
    _encode_misc(asm, item, 0xB200)


def _encode_sxtb(asm: Assembler, item: Item) -> None:
    """Encode sxtb."""
    _encode_misc(asm, item, 0xB240)


def _encode_uxth(asm: Assembler, item: Item) -> None:
    """Encode uxth."""
    _encode_misc(asm, item, 0xB280)


def _encode_uxtb(asm: Assembler, item: Item) -> None:
    """Encode uxtb."""
    _encode_misc(asm, item, 0xB2C0)


def _encode_rev(asm: Assembler, item: Item) -> None:
    """Encode rev."""
    _encode_misc(asm, item, 0xBA00)


HANDLERS: Dict[str, Handler] = {
    "lsls": _encode_lsls,
    "lsrs": _encode_lsrs,
    "asrs": _encode_asrs,
    "adds": _encode_adds,
    "subs": _encode_subs,
    "movs": _encode_movs,
    "mov": _encode_mov,
    "add": _encode_add,
    "sub": _encode_sub,
    "cmp": _encode_cmp,
    "svc": _encode_svc,
    "nop": _encode_nop,
    "bx": _encode_bx,
    "blx": _encode_blx,
    "b": _encode_b,
    "bl": _encode_bl,
    "push": _encode_push,
    "pop": _encode_pop,
    "ldr": _encode_ldr,
    "str": _encode_str,
    "strh": _encode_strh,
    "strb": _encode_strb,
    "ldrsb": _encode_ldrsb,
    "ldrh": _encode_ldrh,
    "ldrb": _encode_ldrb,
    "ldrsh": _encode_ldrsh,
    "adr": _encode_adr,
    "stm": _encode_stm,
    "stmia": _encode_stm,
    "ldm": _encode_ldm,
    "ldmia": _encode_ldm,
    "ands": _encode_ands,
    "eors": _encode_eors,
    "rors": _encode_rors,
    "adcs": _encode_adcs,
    "sbcs": _encode_sbcs,
    "tst": _encode_tst,
    "cmn": _encode_cmn,
    "orrs": _encode_orrs,
    "muls": _encode_muls,
    "bics": _encode_bics,
    "mvns": _encode_mvns,
    "rsbs": _encode_rsbs,
    "negs": _encode_negs,
    "sxth": _encode_sxth,
    "sxtb": _encode_sxtb,
    "uxth": _encode_uxth,
    "uxtb": _encode_uxtb,
    "rev": _encode_rev,
}


def write_item(asm: Assembler, item: Item) -> None:
    """Write final bytes for one item during pass 2."""
    if item.kind != "instr":
        write_data_item(asm, item)
        return
    mnemonic = base_mnemonic(item.mnemonic)
    if mnemonic in EXCLUDED_INSTRUCTIONS:
        asm.errors.add_error(asm.file, item.line, "instruction not in the course subset")
        return
    if mnemonic in MISSING_SUFFIX:
        required = MISSING_SUFFIX[mnemonic]
        asm.errors.add_error(
            asm.file,
            item.line,
            f"use '{required}' (ARMv6-M data-processing instructions set flags)",
        )
        return
    if mnemonic in CONDITIONS:
        _encode_conditional(asm, item, CONDITIONS[mnemonic])
        return
    handler = HANDLERS.get(mnemonic)
    if handler is None:
        asm.errors.add_error(asm.file, item.line, f"unknown mnemonic: {mnemonic}")
        return
    handler(asm, item)
