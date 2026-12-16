# t1_forward.asm - data hazards resolved by forwarding to the Execute stage
        addi $1, $0, 10       # $1 = 10
        addi $2, $1, 5        # rsE = WriteRegM            -> ForwardAE = 10, $2 = 15
        add  $3, $1, $2       # rsE = WriteRegW, rtE = WriteRegM -> 01 / 10, $3 = 25
        sub  $4, $3, $3       # both operands from Memory  -> $4 = 0
        addi $5, $0, 7        # $5 = 7
        addi $5, $5, 1        # $5 = 8
        addi $5, $5, 1        # WriteRegM = WriteRegW = 5: Memory has priority, $5 = 9
        or   $6, $5, $0       # forward from Memory; $0 is never forwarded, $6 = 9
        addi $0, $0, 99       # a write to $0 has no effect ...
        add  $7, $0, $0       # ... and $0 is not forwarded: $7 = 0
        slt  $8, $4, $5       # $8 = (0 < 9) = 1
        and  $9, $8, $6       # $9 = 1 and 9 = 1
        addi $10, $9, 3       # $10 = 4 (address)
        sw   $3, 0($10)       # base address forwarded from Memory: [4] = 25
        sw   $10, 4($10)      # store data and base forwarded: [8] = 4
done:   j    done
