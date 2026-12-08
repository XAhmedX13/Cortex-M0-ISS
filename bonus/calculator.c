/* ===== CSCE 2303 bare-metal runtime: leave this block unchanged =====
 * No headers, standard library, libgcc, heap, or operating system.
 * ARM AAPCS passes arguments/results in r0-r3, matching the course SVC ABI.
 * Naked wrappers contain only basic assembly; the SVC preserves other registers.
 */
#define ISS_CALL __attribute__((naked, noinline, unused)) static
ISS_CALL void iss_putchar(int byte)                     { __asm volatile("svc #0x10\n bx lr"); }
ISS_CALL void iss_puts(const char *text)                 { __asm volatile("svc #0x11\n bx lr"); }
ISS_CALL void iss_putint(int value)                     { __asm volatile("svc #0x12\n bx lr"); }
ISS_CALL void iss_puthex(unsigned value)                { __asm volatile("svc #0x13\n bx lr"); }
ISS_CALL int iss_getchar(void)                          { __asm volatile("svc #0x14\n bx lr"); }
ISS_CALL int iss_getint(void)                           { __asm volatile("svc #0x15\n bx lr"); }
ISS_CALL int iss_read(int fd, void *buf, unsigned n)     { __asm volatile("svc #0x22\n bx lr"); }
ISS_CALL int iss_write(int fd, const void *buf, unsigned n) { __asm volatile("svc #0x23\n bx lr"); }
__attribute__((naked, noreturn)) static void iss_exit(int status) {
    __asm volatile("svc #0x00\n1: b 1b");
}
#undef ISS_CALL
extern unsigned char __bss_start__[], __bss_end__[];
int main(void);
__attribute__((noreturn)) void _start(void) {
    /* The dump loader places .data at its RAM address; clear .bss here. */
    for (unsigned char *p = __bss_start__; p < __bss_end__; ++p) *p = 0;
    iss_exit(main());
}
__attribute__((section(".vectors"), used))
static void *const vectors[2] = { (void *)0x20040000, (void *)_start };
/* ===== end of runtime block: write your program below ===== */

/* One expression or command per line. Examples: 2 + 3 * 4, let x = 14, ans - x. */
enum {
    LINE_CAPACITY = 128,
    MAX_DEPTH = 24,
    MIN_VALUE = -32768,
    MAX_VALUE = 32767,
    VARIABLE_COUNT = 26
};

struct Parser {
    const char *line;
    unsigned position;
    const char *error;
};

static int variables[VARIABLE_COUNT];
static unsigned char variable_set[VARIABLE_COUNT];
static int last_answer;
static int has_answer;

static int is_digit(char c)
{
    return c >= '0' && c <= '9';
}

static int is_letter(char c)
{
    return c >= 'a' && c <= 'z';
}

static int is_name_char(char c)
{
    return is_letter(c) || is_digit(c) || c == '_';
}

static void skip_spaces(struct Parser *parser)
{
    char c = parser->line[parser->position];
    while (c == ' ' || c == '\t' || c == '\r') {
        ++parser->position;
        c = parser->line[parser->position];
    }
}

static int take_char(struct Parser *parser, char expected)
{
    skip_spaces(parser);
    if (parser->line[parser->position] != expected) {
        return 0;
    }
    ++parser->position;
    return 1;
}

/* Match a whole word, so "answer" cannot be mistaken for "ans". */
static int take_word(struct Parser *parser, const char *word)
{
    skip_spaces(parser);
    unsigned end = parser->position;

    while (*word && parser->line[end] == *word) {
        ++end;
        ++word;
    }
    if (*word || is_name_char(parser->line[end])) {
        return 0;
    }
    parser->position = end;
    return 1;
}

/* Leave the cursor at the first error and use zero as a placeholder result. */
static int fail(struct Parser *parser, const char *message)
{
    parser->error = message;
    return 0;
}

static int checked_value(struct Parser *parser, int value)
{
    if (value < MIN_VALUE || value > MAX_VALUE) {
        return fail(parser, "result out of range");
    }
    return value;
}

static int read_number(struct Parser *parser, int negative)
{
    int magnitude = 0;
    int last_digit = negative ? 8 : 7;

    while (is_digit(parser->line[parser->position])) {
        int digit = parser->line[parser->position] - '0';
        /* The last allowed magnitudes are 32767 and 32768. */
        if (magnitude > 3276 || (magnitude == 3276 && digit > last_digit)) {
            return fail(parser, "integer literal out of range");
        }
        magnitude = magnitude * 10 + digit;
        ++parser->position;
    }
    return negative ? -magnitude : magnitude;
}

/* Read a single lowercase variable name and return its array index. */
static int read_variable_name(struct Parser *parser)
{
    skip_spaces(parser);
    char name = parser->line[parser->position];
    if (!is_letter(name) || is_name_char(parser->line[parser->position + 1])) {
        fail(parser, "expected a single lowercase variable name");
        return -1;
    }
    ++parser->position;
    return name - 'a';
}

static int parse_expression(struct Parser *parser, unsigned depth);

static int parse_primary(struct Parser *parser, unsigned depth)
{
    if (take_char(parser, '(')) {
        int value = parse_expression(parser, depth + 1);
        if (!parser->error && !take_char(parser, ')')) {
            return fail(parser, "expected ')'");
        }
        return value;
    }

    char c = parser->line[parser->position];
    if (is_digit(c)) {
        return read_number(parser, 0);
    }
    if (take_word(parser, "ans")) {
        if (!has_answer) {
            return fail(parser, "ans has no value yet");
        }
        return last_answer;
    }
    if (is_letter(c)) {
        int index = read_variable_name(parser);
        if (index < 0) {
            return 0;
        }
        if (!variable_set[index]) {
            return fail(parser, "variable has no value yet");
        }
        return variables[index];
    }
    return fail(parser, "expected a number, variable, or '('");
}

static int parse_unary(struct Parser *parser, unsigned depth)
{
    skip_spaces(parser);
    if (depth >= MAX_DEPTH) {
        return fail(parser, "expression is nested too deeply");
    }
    if (take_char(parser, '+')) {
        return parse_unary(parser, depth + 1);
    }
    if (take_char(parser, '-')) {
        skip_spaces(parser);
        /* Allow -32768 even though positive 32768 is outside the range. */
        if (is_digit(parser->line[parser->position])) {
            return read_number(parser, 1);
        }
        int value = parse_unary(parser, depth + 1);
        if (parser->error) {
            return 0;
        }
        return checked_value(parser, -value);
    }
    return parse_primary(parser, depth);
}

static int parse_term(struct Parser *parser, unsigned depth)
{
    int value = parse_unary(parser, depth);
    while (!parser->error && take_char(parser, '*')) {
        int right = parse_unary(parser, depth);
        if (parser->error) {
            return 0;
        }
        /* Each operand is in the calculator's range, so int arithmetic is safe. */
        value = checked_value(parser, value * right);
    }
    return value;
}

static int parse_expression(struct Parser *parser, unsigned depth)
{
    int value = parse_term(parser, depth);
    while (!parser->error) {
        skip_spaces(parser);
        char op = parser->line[parser->position];
        if (op != '+' && op != '-') {
            break;
        }
        ++parser->position;
        int right = parse_term(parser, depth);
        if (parser->error) {
            return 0;
        }
        if (op == '+') {
            value = checked_value(parser, value + right);
        } else {
            value = checked_value(parser, value - right);
        }
    }
    return value;
}

enum LineStatus {
    END_OF_INPUT,
    LINE_READY,
    LINE_TOO_LONG,
    LINE_HAS_NUL
};

static enum LineStatus read_line(char *line)
{
    unsigned length = 0;
    int too_long = 0;
    int has_nul = 0;
    int c;

    while ((c = iss_getchar()) >= 0 && c != '\n') {
        if (c == 0) {
            has_nul = 1;
        }
        if (length + 1 < LINE_CAPACITY) {
            line[length] = (char)c;
            ++length;
        } else {
            /* Drain the rest so the next call starts on a fresh line. */
            too_long = 1;
        }
    }
    line[length] = '\0';
    if (too_long) {
        return LINE_TOO_LONG;
    }
    if (has_nul) {
        return LINE_HAS_NUL;
    }
    if (c < 0 && length == 0) {
        return END_OF_INPUT;
    }
    return LINE_READY;
}

static int at_end(struct Parser *parser)
{
    skip_spaces(parser);
    if (parser->line[parser->position] != '\0') {
        return fail(parser, "unexpected text");
    }
    return 1;
}

static void print_error(const struct Parser *parser)
{
    iss_puts("error: ");
    iss_puts(parser->error);
    iss_puts(" (column ");
    iss_putint((int)parser->position + 1);
    iss_puts(")\n");
}

static void print_help(void)
{
    iss_puts("Enter an expression with +, -, *, or parentheses.\n");
    iss_puts("Values must be between -32768 and 32767.\n");
    iss_puts("let x = 2 + 3  Store a result in a variable a-z.\n");
    iss_puts("ans           Use the last successful result.\n");
    iss_puts("vars          List assigned variables.\n");
    iss_puts("help          Show these commands.\n");
    iss_puts("quit          Exit the calculator.\n");
}

static void print_variables(void)
{
    int found = 0;
    for (int index = 0; index < VARIABLE_COUNT; ++index) {
        if (variable_set[index]) {
            iss_putchar('a' + index);
            iss_puts(" = ");
            iss_putint(variables[index]);
            iss_putchar('\n');
            found = 1;
        }
    }
    if (!found) {
        iss_puts("No variables assigned.\n");
    }
}

static void evaluate_line(struct Parser *parser)
{
    int target = -1;
    if (take_word(parser, "let")) {
        target = read_variable_name(parser);
        if (target < 0) {
            return;
        }
        if (!take_char(parser, '=')) {
            fail(parser, "expected '='");
            return;
        }
    }

    int value = parse_expression(parser, 0);
    if (parser->error || !at_end(parser)) {
        return;
    }

    /* Change saved values only after the entire line has been accepted. */
    if (target >= 0) {
        variables[target] = value;
        variable_set[target] = 1;
    }
    last_answer = value;
    has_answer = 1;
    iss_putint(value);
    iss_putchar('\n');
}

int main(void)
{
    char line[LINE_CAPACITY];

    for (;;) {
        enum LineStatus status = read_line(line);
        if (status == END_OF_INPUT) {
            return 0;
        }
        if (status == LINE_TOO_LONG) {
            iss_puts("error: line too long\n");
            continue;
        }
        if (status == LINE_HAS_NUL) {
            iss_puts("error: line contains a NUL byte\n");
            continue;
        }

        struct Parser parser;
        parser.line = line;
        parser.position = 0;
        parser.error = 0;
        skip_spaces(&parser);

        if (line[parser.position] == '\0') {
            continue;
        }
        if (take_word(&parser, "quit")) {
            if (at_end(&parser)) {
                return 0;
            }
        } else if (take_word(&parser, "help")) {
            if (at_end(&parser)) {
                print_help();
            }
        } else if (take_word(&parser, "vars")) {
            if (at_end(&parser)) {
                print_variables();
            }
        } else {
            evaluate_line(&parser);
        }
        if (parser.error) {
            print_error(&parser);
        }
    }
}
