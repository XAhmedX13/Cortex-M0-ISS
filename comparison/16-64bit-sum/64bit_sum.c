/* CSCE 2303 comparison template: compile for Cortex-M0 and RV32I. */

unsigned long long sum_sixteen(void)
{
    static const volatile unsigned long long values[16] = {
        0xFFFFFFFFULL, 1, 3, 4,
        5, 6, 7, 8,
        9, 10, 11, 12,
        13, 14, 15, 16
    };

    unsigned long long sum = 0;

    for (unsigned i = 0; i < 16; ++i) {
        sum += values[i];
    }

    return sum;
}