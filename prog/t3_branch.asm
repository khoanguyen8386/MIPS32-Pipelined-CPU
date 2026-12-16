# t3_branch.asm - control hazards and branch data hazards (branch resolved in Decode)
        addi $1, $0, 3
        addi $2, $0, 3        # $2 is still in Execute when beq is decoded
        beq  $1, $2, L1       # branch stall, then $2 forwarded from Memory (ForwardBD); taken
        addi $10, $0, 1       # wrong path: flushed
        addi $11, $0, 1       # never fetched
L1:     addi $3, $0, 4
        addi $20, $0, 0       # independent instruction
        addi $21, $0, 0       # independent instruction
        beq  $1, $3, L9       # operands in the register file: no stall, not taken
        j    L2               # jump: flush 1
        sw   $1, 0($0)        # wrong path: must not store
L2:     beq  $0, $0, L3       # branch immediately after a jump target
        addi $13, $0, 1       # flushed
L3:     addi $5, $0, 0        # loop: sum 1..5 into $6
        addi $6, $0, 0
        addi $7, $0, 5
loop:   addi $5, $5, 1        # i = i + 1
        add  $6, $6, $5       # sum = sum + i
        beq  $5, $7, out      # $5 forwarded from Memory (ForwardAD): no stall
        beq  $0, $0, loop     # backward branch, always taken
out:    sw   $6, 16($0)       # [16] = 15
        j    done
L9:     addi $14, $0, 1       # never reached
done:   j    done
