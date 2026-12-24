# Recursive Fibonacci: computes fib(10) = 55 and prints "FIB(10) = 55\n" via MMIO (0x10000000)

main:
    li   sp, 0x7FC          # Stack pointer inside 4 KB DMEM (word-aligned)
    li   a0, 10             # Argument n = 10
    jal  ra, fib            # Compute fib(10) -> returns in a0 (55)
    mv   s2, a0             # Save final result in s2 (x18)

    # Print "FIB(10) = " via MMIO console at 0x10000000
    lui  t0, 0x10000
    li   t1, 70             # 'F'
    sb   t1, 0(t0)
    li   t1, 73             # 'I'
    sb   t1, 0(t0)
    li   t1, 66             # 'B'
    sb   t1, 0(t0)
    li   t1, 40             # '('
    sb   t1, 0(t0)
    li   t1, 49             # '1'
    sb   t1, 0(t0)
    li   t1, 48             # '0'
    sb   t1, 0(t0)
    li   t1, 41             # ')'
    sb   t1, 0(t0)
    li   t1, 32             # ' '
    sb   t1, 0(t0)
    li   t1, 61             # '='
    sb   t1, 0(t0)
    li   t1, 32             # ' '
    sb   t1, 0(t0)

    # Convert result in s2 (55) to 2 decimal ASCII digits via repeated subtraction by 10
    mv   t2, s2
    li   t3, 0
    li   t4, 10
div10_loop:
    blt  t2, t4, div10_done
    sub  t2, t2, t4
    addi t3, t3, 1
    j    div10_loop
div10_done:
    addi t3, t3, 48         # '0' + tens
    sb   t3, 0(t0)
    addi t2, t2, 48         # '0' + ones
    sb   t2, 0(t0)
    li   t1, 10             # '\n'
    sb   t1, 0(t0)

halt:
    j    halt

# int fib(int n): if (n < 2) return n; return fib(n-1) + fib(n-2);
fib:
    li   t0, 2
    blt  a0, t0, fib_base

    addi sp, sp, -12        # Allocate stack frame
    sw   ra, 8(sp)
    sw   s0, 4(sp)
    sw   s1, 0(sp)

    mv   s0, a0             # s0 = n
    addi a0, s0, -1         # n - 1
    jal  ra, fib
    mv   s1, a0             # s1 = fib(n - 1)

    addi a0, s0, -2         # n - 2
    jal  ra, fib
    add  a0, s1, a0         # fib(n - 1) + fib(n - 2)

    lw   s1, 0(sp)
    lw   s0, 4(sp)
    lw   ra, 8(sp)
    addi sp, sp, 12         # Free stack frame
    ret

fib_base:
    ret