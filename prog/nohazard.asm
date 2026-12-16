# nohazard.asm - Lab 8: a program WITHOUT hazards
# Every instruction that reads a register is at least three instructions after
# the instruction that writes it (nop = sll $0,$0,0 is used as filler).
        addi $1, $0, 5        # $1 = 5
        addi $2, $0, 12       # $2 = 12
        addi $3, $0, 100      # $3 = 100 (base address)
        nop
        add  $4, $1, $2       # $4 = 17
        sub  $5, $2, $1       # $5 = 7
        slt  $6, $1, $2       # $6 = 1
        nop
        and  $7, $4, $5       # $7 = 17 and 7 = 1
        or   $8, $4, $5       # $8 = 17 or 7 = 23
        sw   $4, 0($3)        # [100] = 17
        nop
        sw   $8, 4($3)        # [104] = 23
        lw   $9, 0($3)        # $9 = 17
        nop
        nop
        add  $10, $9, $6      # $10 = 18
        nop
        nop
        nop
        sw   $10, 8($3)       # [108] = 18
