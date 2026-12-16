# forward.asm - Lab 9: data hazards that are solved by FORWARDING (no load-use)
        addi $1, $0, 5        # $1 = 5
        addi $2, $1, 7        # $1 from Memory   (ForwardAE = 10): $2 = 12
        add  $3, $1, $2       # $1 from Writeback (01), $2 from Memory (ForwardBE = 10): $3 = 17
        sub  $4, $3, $1       # $3 from Memory: $4 = 12
        and  $5, $3, $4       # $3 from Writeback, $4 from Memory: $5 = 0
        or   $6, $4, $3       # $4 from Writeback: $6 = 29
        addi $6, $6, 1        # $6 = 30
        addi $6, $6, 1        # Memory and Writeback both hold $6: Memory wins, $6 = 31
        slt  $7, $5, $6       # $7 = 1
        addi $0, $0, 99       # writes to $0 are ignored ...
        add  $8, $0, $7       # ... and $0 is never forwarded: $8 = 1
        addi $9, $0, 64       # $9 = 64 (address)
        sw   $6, 0($9)        # base address forwarded from Memory: [64] = 31
        sw   $9, 4($9)        # store data forwarded: [68] = 64
