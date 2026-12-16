# t4_program.asm - array sum and maximum
        addi $1, $0, 32       # base address of A
        addi $2, $0, 7
        sw   $2, 0($1)
        addi $2, $0, -3
        sw   $2, 4($1)
        addi $2, $0, 25
        sw   $2, 8($1)
        addi $2, $0, 12
        sw   $2, 12($1)
        addi $2, $0, 0
        sw   $2, 16($1)
        addi $2, $0, 9
        sw   $2, 20($1)
        addi $3, $0, 6        # n
        addi $4, $0, 0        # i
        addi $5, $0, 0        # sum
        addi $6, $0, -32768   # max
        add  $7, $1, $0       # p = &A[0]
loop:   beq  $4, $3, end
        lw   $8, 0($7)        # $8 = A[i]
        add  $5, $5, $8       # load-use: stall
        slt  $9, $6, $8       # max < A[i] ?
        beq  $9, $0, skip     # branch on an ALU result: stall
        add  $6, $8, $0       # max = A[i]
skip:   addi $7, $7, 4
        addi $4, $4, 1
        j    loop
end:    sw   $5, 0($0)        # [0] = sum = 50
        sw   $6, 4($0)        # [4] = max = 25
done:   j    done
