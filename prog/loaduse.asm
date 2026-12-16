# loaduse.asm - Lab 10: load-use hazards (one stall each)
        addi $1, $0, 40       # $1 = 40 (base address)
        addi $2, $0, 123
        sw   $2, 0($1)        # [40] = 123
        addi $3, $0, -5
        sw   $3, 4($1)        # [44] = -5
        lw   $4, 0($1)        # $4 = 123
        add  $5, $4, $4       # needs $4 immediately: STALL, then forward from W: $5 = 246
        lw   $6, 4($1)        # $6 = -5
        addi $7, $0, 1        # independent: no stall
        add  $8, $6, $7       # $6 from Writeback (no stall): $8 = -4
        lw   $9, 0($1)        # $9 = 123
        sw   $9, 8($1)        # store data depends on the load: STALL, [48] = 123
        lw   $10, 8($1)       # $10 = 123
        addi $11, $0, 44
        sw   $11, 12($1)      # [52] = 44
        lw   $12, 12($1)      # $12 = 44 (a pointer)
        lw   $13, 0($12)      # address depends on the load: STALL, $13 = [44] = -5
        sub  $14, $10, $13    # $14 = 128
