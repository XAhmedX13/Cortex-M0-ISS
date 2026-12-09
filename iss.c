/* iss.c -- CSCE 2303 Cortex-M0 simulator skeleton.
   Build from repository root: gcc -std=c11 -O2 -Wall -Wextra -o iss iss.c decoder.c disassembler.c
   Run: ./iss prog.dump */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <stdbool.h>
#include <ctype.h>    // for hexadecimal conversion
#include <errno.h>    // for detecting numeric conversion errors, for example overflowing command-line limit
#include <inttypes.h> // for PRIx32, PRId32, etc.
#include "decoder.h"
#include "disassembler.h"

#define ROM_BASE 0x00000000u
#define ROM_SIZE (1u << 20) /* 1 MB   */
#define RAM_BASE 0x20000000u
#define RAM_SIZE (256u << 10) /* 256 KB */
#define MAX_INSTR 100000000ull

uint8_t rom[ROM_SIZE], ram[RAM_SIZE]; // simulated ROM and RAM
uint32_t r[16]; /* r[13] = sp, r[14] = lr, r[15] = pc */
int N, Z, C, V; /* the APSR flags */
uint64_t instret; // retired instruction count
uint64_t cycles; // simulated cycle count
bool cpu_m0plus = false; // use Cortex-M0+ timing
uint64_t max_instr = MAX_INSTR; // default to 100m
FILE *trace_file;               // Open trace output stream, default to NULL (not requested trace)
bool exit_requested; // guest requested exit
int exit_status; // requested exit status
int input_pending[2], input_count; // input lookahead buffer and byte count
uint32_t text_start; // lowest loaded .text address
uint64_t text_end; // 64 bits to avoid overflow
bool has_text; // whether .text bytes were loaded
uint32_t rand_state = 2463534242u; // pseudorandom generator state
bool trace_enabled = true; // whether instruction tracing is enabled

struct memory_write
{
    uint32_t addr, value;
    int size;
};

struct memory_write writes[16]; // memory writes for the current instruction
size_t write_count; // number of recorded writes
int recording_writes; // whether to record memory writes

void load_error(const char *message)
{
    fprintf(stderr, "load error: %s\n", message);
    exit(253);
} // the input program could not be loaded; status 253
// the loader uses this function before execution

// separate fetch diagnostics from data-access diagnostics
uint32_t fetch_halfword(uint32_t addr);

void fault(const char *kind)
{
    fprintf(stderr, "FAULT %s at pc=0x%08x\n", kind, r[15]);
    exit(255);
}

// Pointer to the byte at addr, or NULL if addr is unmapped
uint8_t *mem_ptr(uint32_t addr)
{
    if (addr - ROM_BASE < ROM_SIZE)
        return &rom[addr - ROM_BASE];
    if (addr - RAM_BASE < RAM_SIZE)
        return &ram[addr - RAM_BASE];
    return NULL;
}

uint32_t read_mem(uint32_t addr, int size) /* size = 1, 2 or 4 */
{
    if (addr % size)
        fault("UNALIGNED");
    uint8_t *p = mem_ptr(addr);
    if (!p)
        fault("BUS");
    uint32_t v = 0;
    for (int i = size - 1; i >= 0; i--) /* little-endian */
        v = (v << 8) | p[i];

    return v;
}

void write_mem(uint32_t addr, uint32_t v, int size)
{
    if (addr % size)
        fault("UNALIGNED");
    if (addr - RAM_BASE >= RAM_SIZE)
        fault("BUS"); /* only RAM is writable */
    if (recording_writes)
    {
        // PUSH/STM can write at most sixteen registers per instruction.
        if (write_count >= sizeof writes / sizeof writes[0])
            abort();
        uint32_t mask = size == 4 ? UINT32_MAX : (1u << (size * 8)) - 1;

        writes[write_count++] = (struct memory_write){addr, v & mask, size};
    }

    for (int i = 0; i < size; i++)
        ram[addr - RAM_BASE + i] = (uint8_t)(v >> (8 * i));
}

// readelf reserves 35 characters for up to sixteen bytes. Never parse ASCII

/*
purpose: Load bytes from a readelf hex dump into simulated ROM and RAM.
        Track the lowest .text address and the exclusive end of .text for disassembly.
input: path points to the dump file to open in text mode.
output: No return value. Updates mapped memory and the .text bounds. An open failure,
        malformed or unreadable dump, or dump with no data terminates with status 253.
helper functions used: mem_ptr maps guest addresses to ROM or RAM bytes,
                        and load_error reports an invalid dump and terminates.
*/
void load_dump(const char *path)
{
    // open the dump for line-by-line reading.
    FILE *f = fopen(path, "r");
    if (!f)
    {
        // report the path and the system error before exiting with the loader status.
        perror(path);
        exit(253);
    }
    
    has_text = false;
    text_start = 0;
    text_end = 0; // reseting section metadata
    // track whether the current section is .text.
    bool in_text = false;
    // count bytes loaded across all sections.
    size_t count = 0;

    char line[256]; // process one buffered line at a time.

    while (fgets(line, sizeof line, f))
    {
        // reject a line that filled the buffer before its newline or end of file.
        if (!strchr(line, '\n') && !feof(f))
            load_error("line too long"); // additional defensive behavior
        
        // skip indentation before checking the line prefix.
        char *s = line;
        while (*s == ' ' || *s == '\t')
            s++;
        
        // section headers switch the parser into or out of .text tracking.
        if (strncmp(s, "Hex dump of section ", 20) == 0)
        {
            in_text = strncmp(s, "Hex dump of section '.text':", 27) == 0; // updating the current section
            continue;
        }

        // ignore lines that lack the data-row address prefix.
        if (strncmp(s, "0x", 2) != 0)
            continue;
        char *end;

        // clear errno so the conversion check reflects this address.
        errno = 0;
        unsigned long long address = strtoull(s, &end, 16);

        // require a valid 32-bit address followed by the dump field separator.
        if (errno || end == s || address > UINT32_MAX || *end != ' ')
            load_error("invalid address"); // prevent an oversized address from being silently truncated into a valid-looking 32-bit address

        // start just after the address separator and cap parsing at the hex column.
        s = end + 1;
        size_t len = strcspn(s, "\r\n");
        if (len > 35)
            len = 35;
        
        // use -1 to indicate that there is no high nibble waiting for a pair.
        int high = -1;
        // count complete bytes on this row to detect an empty data field.
        size_t bytes = 0;

        for (size_t i = 0; i < len; i++)
        {
            // convert to unsigned char for the character classification and conversion calls.
            unsigned char c = (unsigned char)s[i];
            // allow separators only between complete bytes.
            if (c == ' ' || c == '\t')
            {
                if (high >= 0)
                    load_error("incomplete byte");
                continue;
            }

            // require a hexadecimal digit before converting the nibble.
            if (!isxdigit(c))
                load_error("invalid hex data");

            int digit = c <= '9' ? c - '0' : tolower(c) - 'a' + 10;

            // save the first nibble and wait for the second digit.
            if (high < 0)
            {
                high = digit;
                continue;
            }

            // check the running address before narrowing it for the memory lookup.
            if (address > UINT32_MAX)
                load_error("address overflow");

            // resolve the guest address to a byte in ROM or RAM.
            uint8_t *p = mem_ptr((uint32_t)address);

            if (!p)
                load_error("address outside ROM/RAM");

            *p = (uint8_t)((high << 4) | digit); // each pair of hexadecimal digits becomes one byte

            // extend the .text bounds only for bytes belonging to that section.
            if (in_text)
            {
                // use the first .text byte or a lower subsequent address as the start.
                if (!has_text || address < text_start)
                    text_start = (uint32_t)address;
                
                // record the largest address past a loaded .text byte as the exclusive end.
                if (address + 1 > text_end)
                    text_end = address + 1;
                has_text = true;
            }
            // advance to the next guest byte, clear the nibble state, and update both counts.
            address++;
            high = -1;
            count++;
            bytes++;
        }
        // require at least one complete byte and reject an unmatched final digit.
        if (high >= 0 || !bytes)
            load_error("incomplete data line");
    }

    // distinguish a stream read error from a normal end of file.
    if (ferror(f))
        load_error("cannot read dump");
    // close the input stream before checking whether it supplied any bytes.
    fclose(f);
    if (!count)
        load_error("no data lines found");
}

uint32_t fetch_halfword(uint32_t addr)
{
    uint32_t saved_pc = r[15];
    r[15] = addr;
    uint32_t hw = read_mem(addr, 2);
    r[15] = saved_pc;
    return hw;
}
// temporarily sets r[15] to the fetch address.
// if read_mem() faults, that is the address reported.
// if the fetch succeeds, the original PC is restored.

// The driver handles a trailing wide-looking halfword as data

/*
purpose: Print a Thumb disassembly listing of the loaded .text address range.
input: No parameters. Uses simulated memory and the bounds recorded by load_dump.
output: Writes addresses, encoded halfwords, and assembly to stdout and returns 0
        on success. A final wide prefix with no room for a second halfword is shown
        as .short. Missing .text or an incomplete or misaligned halfword is a load error.
helper functions used:  load_error reports an invalid .text range and terminates,
                        read_mem reads halfwords, decode interprets the instruction encoding,
                        and disassemble formats the decoded instruction.
*/
int disassemble_text(void)
{
    if (!has_text)
        load_error("no .text section found"); // checks that .text exists, then walks its extent
    // walk the loaded range up to its exclusive end using a 64-bit address.
    for (uint64_t address = text_start; address < text_end;)
    {
        // require an even address with two bytes left for the first halfword.
        if ((address & 1) || address + 2 > text_end)
            load_error("incomplete .text halfword");
        
        // use the current guest address as the instruction PC for decoding and formatting.
        uint32_t pc = (uint32_t)address;
        // read the first halfword and initialize the optional second halfword to zero.
        uint16_t hw = (uint16_t)read_mem(pc, 2), hw2 = 0;
        int wide = (hw >> 11) >= 0x1d; // at each address, it fetches the first halfword and determines whether the encoding indicates a wide instruction
        if (wide)
        {
            // print a trailing wide prefix as raw data when a full wide instruction does not fit.
            if (address + 4 > text_end)
            {
                printf("%08" PRIx32 ": %04x .short 0x%04x\n", pc, hw, hw);
                // consume this halfword without passing a partial instruction to the decoder.
                address += 2;
                continue;
            }
            // read the second halfword for a complete 32-bit encoding.
            hw2 = (uint16_t)read_mem(pc + 2, 2);
        }

        // decode the raw halfwords at this PC.
        struct decodedInstruction instruction = decode(hw, hw2, pc);
        char assembly[256];
        // format the decoded instruction into the local text buffer.
        disassemble(instruction, pc, assembly, sizeof assembly);

        // print the address, raw encoding, and mnemonic with operands.
        if (wide)
            printf("%08" PRIx32 ": %04x%04x %s\n", pc, hw, hw2, assembly);
        else
            printf("%08" PRIx32 ": %04x %s\n", pc, hw, assembly);
        
        // advance by four bytes for a wide encoding or two bytes for a narrow one.
        address += wide ? 4 : 2;
    }
    // report successful completion of the listing.
    return 0;
}

void set_result_u64(uint64_t value)
{
    r[0] = (uint32_t)value;
    r[1] = (uint32_t)(value >> 32);
}

/*
purpose: Initialize CPU execution state using the program's vector table.
input:  No parameters. The words at guest addresses 0 and 4 supply the initial
        stack pointer and the Thumb reset vector, respectively.
output: No return value. Clears registers, flags, counters, exit state, and pending
        input count, then sets SP, PC, and LR and enables tracing. A reset vector
        with bit 0 clear triggers an INVSTATE fault.
helper functions used:  read_mem reads the initial stack pointer and reset vector,
                        and fault reports an invalid reset vector and terminates.
*/
void reset(void)
{
    // clear all general-purpose and special register slots.
    memset(r, 0, sizeof r);
    // clear the four APSR condition flags.
    N = Z = C = V = 0;

    // start the retired-instruction and cycle counters at zero.
    instret = 0;
    cycles = 0;

    // clear any previous request to end execution and its status.
    exit_requested = false;
    exit_status = 0;
    // discard buffered input lookahead by resetting its byte count.
    input_count = 0;

    r[13] = read_mem(0, 4) & ~3u; /* initial sp   */
    // 3u has its bottom two bits set
    // its complement has those bits clear,
    // ANDing with it clears SP bits 0 and 1.

    uint32_t pc = read_mem(4, 4); /* reset vector */
    r[15] = pc;                   /* diagnostic uses the reset vector */
    // require the Thumb state bit in the reset vector.
    if (!(pc & 1))
        fault("INVSTATE");
    // clear the Thumb state bit to obtain the address of the first instruction.
    r[15] = pc & ~1u;
    // initialize the link register to all ones.
    r[14] = 0xFFFFFFFFu;
    // enable instruction tracing for the new run.
    trace_enabled = true;
}
// reset() explicitly resets registers, flags, the retirement counter, exit state, and pending-input state,
// including when called after state has already changed, as several values depends on them

void set_nz(uint32_t x)
{
    N = x >> 31;
    Z = (x == 0);
}

// Two bytes of lookahead let GETINT leave a sign with no digits unread
int input_byte(void)
{
    return input_count ? input_pending[--input_count] : getchar();
}

void unread_byte(int c)
{
    if (c != EOF)
        input_pending[input_count++] = c;
}

// GETCHAR and GETINT share these helpers so input read ahead by GETINT remains visible to the next service

uint32_t input_integer(void)
{
    int c;
    do
    {
        c = input_byte();
    } while (c == ' ' || (c >= 9 && c <= 13));
    int sign = 0;
    if (c == '+' || c == '-')
    {
        sign = c;
        c = input_byte();
    }
    if (c < '0' || c > '9')
    {
        unread_byte(c);
        if (sign)
            unread_byte(sign);
        return 0;
    }
    uint32_t value = 0;
    do
    {
        value = value * 10u + (unsigned)(c - '0');
        c = input_byte();
    } while (c >= '0' && c <= '9');
    unread_byte(c);
    return sign == '-' ? 0u - value : value;
}

uint32_t next_random(void)
{
    uint32_t x = rand_state;
    // Xorshift32 algorithm, period 2^32-1
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;

    rand_state = x;
    return x;
}

void dump_memory(uint32_t address, uint32_t count)
{
    for (uint32_t i = 0; i < count;)
    {
        uint32_t row_address = address + i;

        fprintf(stderr, "%08" PRIx32 ":", row_address);

        uint32_t row_count = count - i;
        if (row_count > 16)
            row_count = 16; // dump at most 16 bytes per row

        for (uint32_t j = 0; j < row_count; ++j)
        {
            uint8_t byte = (uint8_t)read_mem(address + i + j, 1); // invalid addresses will fault
            fprintf(stderr, " %02" PRIx8, byte);
        }

        fputc('\n', stderr);
        i += row_count;
    }
}

/*
purpose: Handle the simulator service selected by a guest Thumb SVC instruction.
input:  n is the service number encoded in the instruction. Services take guest
        arguments in r[0] through r[2] as needed.
output: No C return value. Depending on the service, writes results to r[0] or
        r[1]:r[0], transfers bytes between guest memory and host streams, prints
        diagnostics, requests exit, or changes the trace state. An unknown service
        triggers an UNDEFINED fault.
helper functions used:  input_byte reads from shared console input, input_integer parses decimal input,
                        read_mem reads guest memory, write_mem stores bytes in guest RAM,
                        set_result_u64 splits the cycle result across r[0] and r[1],
                        next_random generates a pseudorandom word, dump_memory prints guest memory,
                        and fault handles unknown services.
*/
void svc(int n)
{
    // dispatch on the SVC immediate supplied by the decoder.
    switch (n)
    {
    case 0x00:
        // signal the execution loop to stop after the service returns.
        exit_requested = true;
        // take the process exit status from the low eight bits of r[0].
        exit_status = r[0] & 0xff;
        break; /* EXIT    */

    case 0x10:
        // send the low byte of r[0] to stdout.
        putchar(r[0] & 0xff);
        break; /* PUTCHAR */

    case 0x11:
        // walk the guest string at r[0] until a zero byte is encountered.
        for (uint32_t a = r[0]; read_mem(a, 1); a++) /* PUTS    */
            // emit the current guest byte to stdout.
            putchar(read_mem(a, 1));
        break;

    case 0x12:
        // interpret r[0] as a signed 32-bit integer and print it in decimal.
        printf("%d", (int32_t)r[0]);
        break; /* PUTINT  */

    case 0x13:
        // print the 32-bit bit pattern in r[0] as hexadecimal.
        printf("0x%08" PRIX32, r[0]);
        break; // PUTHEX

    case 0x14:
    { // GETCHAR
        // consume a buffered byte first when lookahead is pending.
        int c = input_byte();
        // return the byte in r[0], using all ones to signal end of input.
        r[0] = c == EOF ? UINT32_MAX : (uint32_t)c;
        break;
    }

    case 0x15:
        // read a decimal integer from the shared input stream into r[0].
        r[0] = input_integer();
        break; // GETINT

    case 0x22:
    { // READ
        // accept only the standard input descriptor for READ.
        if (r[0] != 0)
        {
            r[0] = (uint32_t)-9; // invalid file descriptor, gives 0xFFFFFFF7
            break;
        }

        // take the destination guest address and requested byte count from r[1] and r[2].
        uint32_t addr = r[1];
        uint32_t count = r[2];
        // track the number of bytes successfully stored in guest memory.
        uint32_t actual = 0;

        // read up to the requested number of bytes.
        while (actual < count)
        {
            int byte = input_byte();
            // stop on end of input before attempting a guest memory write.
            if (byte == EOF)
                break;
            // validate only bytes actually obtained from stdin
            write_mem(addr + actual, (uint32_t)byte, 1); // accepts RAM only
            // count the byte
            actual++;
        }
        // return the transferred byte count, which can be short at end of input.
        r[0] = actual;
        break;
    }

    case 0x23:
    { // WRITE
        // check that WRITE targets one of the two supported output streams.
        if (r[0] != 1 && r[0] != 2)
        { // 1 for stdout or 2 for stderr, otherwise invalid file descriptor
            // return the bad-file-descriptor value in r[0].
            r[0] = (uint32_t)-9; // 0xFFFFFFF7
            break;
        }
        // select the host stream that corresponds to the guest descriptor.
        FILE *stream = r[0] == 1 ? stdout : stderr;
        // take the source guest address and requested byte count from r[1] and r[2].
        uint32_t addr = r[1];
        uint32_t count = r[2];
        
        // validate the entire buffer before producing any output
        for (uint32_t i = 0; i < count; i++)
            // read each address for validation and discard the byte from this pass.
            (void)read_mem(addr + i, 1);
        
        for (uint32_t i = 0; i < count; i++)
            // read the validated guest bytes again and write them to the selected stream.
            fputc((int)read_mem(addr + i, 1), stream);
        // return the requested byte count in r[0].
        r[0] = count;
        break;
    }

    case 0x30:
    { // INSTRET
        // step() increments instret after svc() returns
        uint64_t retired = instret + 1; // include the current instruction in the count

        r[0] = (uint32_t)retired;         // lower 32 bits
        r[1] = (uint32_t)(retired >> 32); // upper 32 bits
        break;
    }

    case 0x40:
    { // DUMP_REGS
        // use register numbers for r0 through r12 and aliases for SP, LR, and PC.
        const char *names[] = {
            "r0", "r1", "r2", "r3",
            "r4", "r5", "r6", "r7",
            "r8", "r9", "r10", "r11",
            "r12", "sp", "lr", "pc"};

        // print all sixteen register values to stderr in register order.
        for (int i = 0; i < 16; i++)
            fprintf(stderr, "%s=%08" PRIx32 " ", names[i], r[i]);

        // append the four condition flags in NZCV order and end the line.
        fprintf(stderr, "NZCV=%d%d%d%d\n", N, Z, C, V);
        break;
    }

    case 0x31: // CYCLES
        // include the current SVC cycle and return the 64-bit count in r[1]:r[0].
        set_result_u64(cycles + 1);
        break;

    case 0x32: // RAND
        // advance the pseudorandom state and return the next word in r[0].
        r[0] = next_random();
        break;

    case 0x41: // DUMP_MEM
        // print r[1] bytes of guest memory starting at r[0] to stderr.
        dump_memory(r[0], r[1]);
        break;

    case 0x42: // TRACE_ON
        // enable subsequent instruction trace output.
        trace_enabled = true;
        break;

    case 0x43: // TRACE_OFF
        // disable subsequent instruction trace output.
        trace_enabled = false;
        break;

    default:
        // report an unsupported service as an undefined-instruction fault.
        fault("UNDEFINED");
    }
}

// for sorting addresses
int compare_writes(const void *a, const void *b)
{
    const struct memory_write *x = a, *y = b;
    return (x->addr > y->addr) - (x->addr < y->addr);
}

// for writing an instruction trace
// example output: 00000102 b401 sp=2003fffc [2003fffc]=00000200 NZCV=0000
// 00000102 is the instruction address, and b401 encodes the 16-bit push {r0}.
// sp=2003fffc shows the new stack pointer after the push.
// [2003fffc]=00000200 shows the 32-bit value from r0 written to that address.
// NZCV=0000 shows that the negative, zero, carry, and overflow flags are all clear.
void trace_instruction(uint32_t pc, uint32_t hw, uint32_t hw2,
                            int wide, const uint32_t before[15])
{
    if (!trace_file || !trace_enabled)
        return;
    const char *names[] = {
        "r0", "r1", "r2", "r3", "r4", "r5", "r6", "r7",
        "r8", "r9", "r10", "r11", "r12", "sp", "lr"};
    fprintf(trace_file, "%08" PRIx32 " %04" PRIx32, pc, hw);
    if (wide)
        fprintf(trace_file, "%04" PRIx32, hw2);
    for (int i = 0; i < 15; i++)
        if (r[i] != before[i])
            fprintf(trace_file, " %s=%08" PRIx32, names[i], r[i]);
    qsort(writes, write_count, sizeof writes[0], compare_writes);
    for (size_t i = 0; i < write_count; i++)
        fprintf(trace_file, " [%08" PRIx32 "]=%0*" PRIx32,
                writes[i].addr, writes[i].size * 2, writes[i].value);
    fprintf(trace_file, " NZCV=%d%d%d%d\n", N, Z, C, V);
}

uint32_t calculate_addr(struct decodedInstruction instruction)
{
    uint32_t n = r[instruction.rn];
    switch (instruction.instructionFormat)
    {
    case FMT_MEM_REG:
        return n + r[instruction.rm];
    case FMT_MEM_IMM:
        return n + instruction.imm;
    case FMT_MEM_LITERAL:
        return ((r[15] + 4) & ~3u) + instruction.imm;
    case FMT_MEM_SP:
        return n + instruction.imm;
    default:
        return 0;
    }
}

int cond_passed(int cond)
{
    switch (cond)
    {
    case 0x0:
        return Z == 1; /* EQ */
    case 0x1:
        return Z == 0; /* NE */
    case 0x2:
        return C == 1; /* CS/HS */
    case 0x3:
        return C == 0; /* CC/LO */
    case 0x4:
        return N == 1; /* MI */
    case 0x5:
        return N == 0; /* PL */
    case 0x6:
        return V == 1; /* VS */
    case 0x7:
        return V == 0; /* VC */
    case 0x8:
        return C == 1 && Z == 0; /* HI */
    case 0x9:
        return !(C == 1 && Z == 0); /* LS */
    case 0xA:
        return N == V; /* GE */
    case 0xB:
        return N != V; /* LT */
    case 0xC:
        return Z == 0 && N == V; /* GT */
    case 0xD:
        return !(Z == 0 && N == V); /* LE */
    }
    return 1;
}

uint64_t branch_penalty(void)
{
    return cpu_m0plus ? 1u : 2u;
}

/* Execute one instruction. r[15] holds the address of the current
   instruction; an instruction that reads pc must see r[15] + 4. */
void step(void)
{
    uint32_t pc = r[15];
    uint32_t before[15];
    uint64_t instruction_cycles = 1;
    memcpy(before, r, sizeof before);
    write_count = 0;
    recording_writes = 1;

    uint32_t hw = fetch_halfword(pc);
    uint32_t hw2 = 0;
    int wide = (hw >> 11) >= 0x1d;
    if (wide)
        hw2 = fetch_halfword(pc + 2);
    uint32_t next = pc + (wide ? 4u : 2u);

    struct decodedInstruction instruction = decode(hw, hw2, pc);
    uint32_t n, m, res = 0, addr, v;
    switch (instruction.operation)
    {
    case OP_INVALID:
        fault("UNDEFINED");
        break;
    case OP_UNDEFINED:
        fault("UNDEFINED");
        break;

    // Move instructions
    case OP_MOV:
        if (instruction.instructionFormat == FMT_MOV_REG ||
            instruction.instructionFormat == FMT_MOVS_REG)
        {
            res = instruction.rm == 15 ? pc + 4u : r[instruction.rm];
        }
        else
        {
            res = instruction.imm;
        }
        if (instruction.rd == 15)
        {
            next = res & ~1u;
            instruction_cycles += branch_penalty();
        }
        else
        {
            r[instruction.rd] = instruction.rd == 13 ? res & ~3u : res;
        }
        break;
    case OP_MVN:
        res = ~r[instruction.rm];
        r[instruction.rd] = res;
        break;

    // Arthemitic instructions
    case OP_ADD:
        n = instruction.rn == 15 ? pc + 4u : r[instruction.rn];
        m = instruction.rm == 15 ? pc + 4u : r[instruction.rm];
        if (instruction.instructionFormat != FMT_ALU_REG3 &&
            instruction.instructionFormat != FMT_REG2)
        {
            m = instruction.imm;
        }
        res = n + m;
        if (instruction.rd == 15)
        {
            next = res & ~1u;
            instruction_cycles += branch_penalty();
        }
        else
        {
            r[instruction.rd] = instruction.rd == 13 ? res & ~3u : res;
        }
        if (instruction.sets_flags)
        {
            C = (res < n);
            V = !(n >> 31 ^ m >> 31) && (res >> 31 ^ n >> 31);
        }
        break;
    case OP_ADR:
    {
        uint32_t aligned_pc = (pc + 4) & ~3u;
        r[instruction.rd] = aligned_pc + instruction.imm;
        break;
    }
    case OP_ADC:
        n = r[instruction.rn];
        m = r[instruction.rm];
        uint64_t sum = (uint64_t)n + m + C;
        res = (uint32_t)sum;
        r[instruction.rd] = res;
        if (instruction.sets_flags)
        {
            C = (sum >> 32) & 1;
            V = !(n >> 31 ^ m >> 31) && (res >> 31 ^ n >> 31);
        }
        break;
    case OP_SUB:
        n = r[instruction.rn];
        m = r[instruction.rm];
        if (instruction.instructionFormat != FMT_ALU_REG3)
        {
            m = instruction.imm;
        }
        res = n - m;
        r[instruction.rd] = res;
        if (instruction.sets_flags)
        {
            C = (n >= m);
            V = (n >> 31 ^ m >> 31) && (n >> 31 ^ res >> 31);
        }
        break;
    case OP_SBC:
        n = r[instruction.rn];
        m = r[instruction.rm];
        uint64_t sub = (uint64_t)n - m - !C;
        res = (uint32_t)sub;
        r[instruction.rd] = res;
        if (instruction.sets_flags)
        {
            C = ((uint64_t)n >= ((uint64_t)m + !C));
            V = (n >> 31 ^ m >> 31) && (n >> 31 ^ res >> 31);
        }
        break;
    case OP_RSB:
        n = r[instruction.rn];
        res = 0 - n;
        r[instruction.rd] = res;
        if (instruction.sets_flags)
        {
            C = (n == 0);
            V = n >> 31 && res >> 31;
        }
        break;
    case OP_MUL:
        n = r[instruction.rn];
        m = r[instruction.rm];
        res = n * m;
        r[instruction.rd] = res;
        break;

    // Logic and shifts
    case OP_AND:
        n = r[instruction.rn];
        m = r[instruction.rm];
        res = n & m;
        r[instruction.rd] = res;
        break;
    case OP_ORR:
        n = r[instruction.rn];
        m = r[instruction.rm];
        res = n | m;
        r[instruction.rd] = res;
        break;
    case OP_EOR:
        n = r[instruction.rn];
        m = r[instruction.rm];
        res = n ^ m;
        r[instruction.rd] = res;
        break;
    case OP_BIC:
        n = r[instruction.rn];
        m = r[instruction.rm];
        res = n & ~m;
        r[instruction.rd] = res;
        break;
    case OP_TST:
        n = r[instruction.rn];
        m = r[instruction.rm];
        res = n & m;
        break;
    case OP_LSL:
        n = r[instruction.rn];
        m = r[instruction.rm] & 0xFF;
        int carry = C;
        if (instruction.instructionFormat == FMT_SHIFT_IMM)
        {
            n = r[instruction.rm];
            m = instruction.imm;
        }
        if (m == 0)
        {
            res = n;
        }
        else if (m < 32)
        {
            res = n << m;
            carry = (n >> (32 - m)) & 1;
        }
        else if (m == 32)
        {
            res = 0;
            carry = n & 1;
        }
        else
        {
            res = 0;
            carry = 0;
        }
        r[instruction.rd] = res;
        if (instruction.sets_flags)
        {
            C = carry;
        }
        break;
    case OP_LSR:
        n = r[instruction.rn];
        m = r[instruction.rm] & 0xFF;
        carry = C;
        if (instruction.instructionFormat == FMT_SHIFT_IMM)
        {
            n = r[instruction.rm];
            m = instruction.imm;
            if (m == 0)
            {
                m = 32;
            }
        }

        if (m == 0)
        {
            res = n;
        }
        else if (m < 32)
        {
            res = n >> m;
            carry = (n >> (m - 1)) & 1;
        }
        else if (m == 32)
        {
            res = 0;
            carry = n >> 31;
        }
        else
        {
            res = 0;
            carry = 0;
        }

        r[instruction.rd] = res;

        if (instruction.sets_flags)
        {
            C = carry;
        }
        break;
    case OP_ASR:
        n = r[instruction.rn];
        m = r[instruction.rm] & 0xFF;
        if (instruction.instructionFormat == FMT_SHIFT_IMM)
        {
            n = r[instruction.rm];
            m = instruction.imm;
            if (m == 0)
            {
                m = 32;
            }
        }
        int sign = n >> 31;
        carry = C;
        if (m == 0)
        {
            res = n;
        }
        else if (m < 32)
        {
            res = n >> m;
            if (sign)
            {
                res |= (UINT32_MAX << (32 - m));
            }
            carry = (n >> (m - 1)) & 1;
        }
        else
        {
            res = sign ? UINT32_MAX : 0;
            carry = sign;
        }
        r[instruction.rd] = res;

        if (instruction.sets_flags)
        {
            C = carry;
        }
        break;
    case OP_ROR:
        n = r[instruction.rn];
        m = r[instruction.rm] & 0xFF;
        carry = C;
        if (m == 0)
        {
            res = n;
        }
        else
        {
            m %= 32;
            if (m == 0)
            {
                res = n;
                carry = n >> 31;
            }
            else
            {
                res = (n >> m) | (n << (32 - m));
                carry = (res >> 31);
            }
        }
        r[instruction.rd] = res;
        if (instruction.sets_flags)
        {
            C = carry;
        }
        break;

    // Compare
    case OP_CMP:
        n = r[instruction.rn];
        m = r[instruction.rm];
        if (instruction.instructionFormat == FMT_CMP_IMM8)
        {
            m = instruction.imm;
        }
        res = n - m;
        C = (n >= m);
        V = (n >> 31 ^ m >> 31) && (n >> 31 ^ res >> 31);
        break;
    case OP_CMN:
        n = r[instruction.rn];
        m = r[instruction.rm];
        res = n + m;
        C = (res < n);
        V = !(n >> 31 ^ m >> 31) && (res >> 31 ^ n >> 31);
        break;

    // Extend and reverse
    case OP_SXTB:
        n = r[instruction.rm] & 0xFF;
        sign = n >> 7;
        r[instruction.rd] = sign ? (n | (UINT32_MAX << 8)) : n;
        break;
    case OP_SXTH:
        n = r[instruction.rm] & 0xFFFF;
        sign = n >> 15;
        r[instruction.rd] = sign ? (n | (UINT32_MAX << 16)) : n;
        break;
    case OP_UXTB:
        r[instruction.rd] = r[instruction.rm] & 0xFF;
        break;
    case OP_UXTH:
        r[instruction.rd] = r[instruction.rm] & 0xFFFF;
        break;
    case OP_REV:
        n = r[instruction.rm];
        r[instruction.rd] = ((n >> 24) & 0xFF) | ((n >> 8) & 0xFF00) | ((n << 8) & 0xFF0000) | ((n << 24) & 0xFF000000);
        break;

    // Load and store
    case OP_LDR:
        addr = calculate_addr(instruction);
        r[instruction.rd] = read_mem(addr, 4);
        instruction_cycles += 1;
        break;
    case OP_LDRB:
        addr = calculate_addr(instruction);
        r[instruction.rd] = read_mem(addr, 1);
        instruction_cycles += 1;
        break;
    case OP_LDRH:
        addr = calculate_addr(instruction);
        r[instruction.rd] = read_mem(addr, 2);
        instruction_cycles += 1;
        break;
    case OP_LDRSB:
        addr = calculate_addr(instruction);
        res = read_mem(addr, 1);
        sign = res >> 7;
        r[instruction.rd] = sign ? res | (UINT32_MAX << 8) : res;
        instruction_cycles += 1;
        break;
    case OP_LDRSH:
        addr = calculate_addr(instruction);
        res = read_mem(addr, 2);
        sign = res >> 15;
        r[instruction.rd] = sign ? res | (UINT32_MAX << 16) : res;
        instruction_cycles += 1;
        break;
    case OP_STR:
        v = r[instruction.rd];
        addr = calculate_addr(instruction);
        write_mem(addr, v, 4);
        instruction_cycles += 1;
        break;
    case OP_STRB:
        v = r[instruction.rd];
        addr = calculate_addr(instruction);
        write_mem(addr, v, 1);
        instruction_cycles += 1;
        break;
    case OP_STRH:
        v = r[instruction.rd];
        addr = calculate_addr(instruction);
        write_mem(addr, v, 2);
        instruction_cycles += 1;
        break;

    // Multiple
    case OP_LDM:
        addr = r[instruction.rn];
        for (int i = 0; i < 16; ++i)
        {
            if (instruction.regList & (1u << i))
            {
                r[i] = read_mem(addr, 4);
                addr += 4;
                instruction_cycles += 1;
            }
        }
        if (!(instruction.regList & (1u << instruction.rn)))
        {
            r[instruction.rn] = addr;
        }
        break;
    case OP_STM:
        addr = r[instruction.rn];
        for (int i = 0; i < 16; ++i)
        {
            if (instruction.regList & (1u << i))
            {
                write_mem(addr, r[i], 4);
                addr += 4;
                instruction_cycles += 1;
            }
        }
        r[instruction.rn] = addr;
        break;
    case OP_PUSH:
        for (int i = 15; i >= 0; --i)
        { /* lowest register at lowest address */
            if (instruction.regList & (1u << i))
            {
                r[13] -= 4;
                write_mem(r[13], r[i], 4);
                instruction_cycles += 1;
            }
        }
        break;
    case OP_POP:
        for (int i = 0; i < 8; ++i)
        {
            if (instruction.regList & (1u << i))
            {
                r[i] = read_mem(r[13], 4);
                r[13] += 4;
                instruction_cycles += 1;
            }
        }

        if (instruction.regList & (1u << 15))
        {
            uint32_t val = read_mem(r[13], 4);
            instruction_cycles += 1;
            r[13] += 4;
            if (!(val & 1))
                fault("INVSTATE"); /* Thumb-only: bit 0 must be set */
            next = val & ~1u;
            instruction_cycles += branch_penalty();
        }
        break;

    // Control
    case OP_B:
        if (instruction.instructionFormat == FMT_BRANCH_COND && !cond_passed(instruction.condition))
            break;
        next = pc + 4 + instruction.offset;
        instruction_cycles += branch_penalty();
        break;
    case OP_BL:
        r[14] = (pc + 4) | 1;
        next = pc + 4 + instruction.offset;
        instruction_cycles += branch_penalty();
        instruction_cycles += 1;
        break;
    case OP_BX:
    case OP_BLX:
    {
        uint32_t target = r[instruction.rm];
        if (!(target & 1))
            fault("INVSTATE"); /* Thumb-only: bit 0 must be set */
        if (instruction.operation == OP_BLX)
            r[14] = (pc + 2) | 1; /* BLX reg is a 2-byte instruction */
        next = target & ~1u;      /* strip the state bit */
        instruction_cycles += branch_penalty();
        break;
    }

    // System
    case OP_SVC:
        recording_writes = 0; /* Service writes are not instruction writes. */
        svc(instruction.imm);
        break;
    case OP_NOP:
        break;
    }
    if (instruction.sets_flags)
    {
        N = (res >> 31);
        Z = (res == 0);
    }

    r[15] = next;
    instret++;
    recording_writes = 0;
    trace_instruction(pc, hw, hw2, wide, before);
    cycles += instruction_cycles;
}

int usage(const char *program)
{
    fprintf(stderr, "usage: %s [--disasm] [--max-instr N] [--trace FILE] [--seed N] [--cpu m0|m0plus] PROGRAM\n", program);
    return 2;
} // CLI errors return status 2

int main(int argc, char **argv)
{
    const char *program = NULL, *trace_path = NULL;
    int disasm = 0;
    for (int i = 1; i < argc; i++)
    {
        if (!strcmp(argv[i], "--disasm"))
            disasm = 1;
        else if (!strcmp(argv[i], "--trace"))
        {
            if (++i == argc)
                return usage(argv[0]);
            trace_path = argv[i];
        }
        else if (!strcmp(argv[i], "--max-instr"))
        {
            if (++i == argc || !argv[i][0])
                return usage(argv[0]);
            for (const char *p = argv[i]; *p; p++)
                if (*p < '0' || *p > '9')
                    return usage(argv[0]);
            errno = 0;
            char *end; // zero is accepted; it prevents any instruction from executing
            max_instr = strtoull(argv[i], &end, 10);
            if (errno || *end)
                return usage(argv[0]);
        }
        else if (!strcmp(argv[i], "--seed"))
        {
            if (++i == argc || !argv[i][0])
                return usage(argv[0]);

            errno = 0;
            char *end;
            unsigned long long value = strtoull(argv[i], &end, 0);
            if (errno || *end || value > UINT32_MAX)
                return usage(argv[0]);

            rand_state = (uint32_t)value;
        }
        else if (!strcmp(argv[i], "--cpu"))
        {
            if (++i == argc)
                return usage(argv[0]);

            if (!strcmp(argv[i], "m0"))
                cpu_m0plus = false;
            else if (!strcmp(argv[i], "m0plus"))
                cpu_m0plus = true;
            else
                return usage(argv[0]);
        }
        else if (argv[i][0] == '-' || program)
            return usage(argv[0]);
        else
            program = argv[i];
    }
    if (!program)
        return usage(argv[0]);
    // the parser rejects missing option values, unknown options, multiple program paths, and a missing program path

    load_dump(program);
    if (disasm)
        return disassemble_text();
    if (trace_path)
    {
        trace_file = fopen(trace_path, "w");
        if (!trace_file)
        {
            perror(trace_path);
            return 2;
        }
    }
    reset();
    while (!exit_requested)
    {
        if (instret >= max_instr)
        {
            fprintf(stderr, "LIMIT at pc=0x%08" PRIx32 "\n", r[15]);
            return 254;
        }
        step();
    }
    if (trace_file && fclose(trace_file))
    {
        perror(trace_path);
        return 2;
    }
    return exit_status;
}
