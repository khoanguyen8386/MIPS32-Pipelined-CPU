# t2_lwstall.asm - load-use hazards: one stall cycle each
        addi $1, $0, 40       # $1 = 40 (base address)
        addi $2, $0, 123
        sw   $2, 0($1)        # [40] = 123
        addi $3, $0, -5
        sw   $3, 4($1)        # [44] = -5
        lw   $4, 0($1)        # $4 = 123
        add  $5, $4, $4       # uses $4 immediately: stall, then forward from W, $5 = 246
        lw   $6, 4($1)        # $6 = -5
        addi $7, $0, 1        # independent instruction: no stall
        add  $8, $6, $7       # $6 forwarded from Writeback, $8 = -4
        lw   $9, 0($1)        # $9 = 123
        sw   $9, 8($1)        # store data depends on the load: stall, [48] = 123
        addi $12, $0, 52
        sw   $12, 12($1)      # [52] = 52
        lw   $13, 12($1)      # $13 = 52 (a pointer)
        lw   $14, -12($13)    # address depends on the load: stall, $14 = [40] = 123
        lw   $15, 0($13)      # $15 = 52
        beq  $15, $12, ok     # branch operand from a load: two stall cycles, taken
        addi $16, $0, 1       # flushed
ok:     addi $17, $0, 2       # $17 = 2
done:   j    done
