/* Benchmark input: n = 15. Expected result: 610. */
unsigned fibonacci(unsigned n)
{
    if (n < 2)
        return n;

    return fibonacci(n - 1) + fibonacci(n - 2);
}
