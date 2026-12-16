# decode.asm - Labs 6 and 7: one instruction of each type
# The register file is PRELOADED by the testbench (no Writeback stage yet):
#   $1 = 5, $2 = 12, $3 = 3, $4 = 7, $5 = 11, $6 = -10, $7 = 0x80
        add  $8, $1, $2       # R-type: 5 + 12
        sub  $9, $5, $3       # R-type: 11 - 3
        and  $10, $2, $4      # R-type: 12 and 7
        or   $11, $1, $4      # R-type: 5 or 7
        slt  $12, $6, $1      # R-type: -10 < 5
        addi $13, $2, -20     # I-type: 12 + (-20)
        lw   $14, 8($7)       # I-type: address 0x80 + 8
        sw   $4, -4($7)       # I-type: address 0x80 - 4, data $4
        beq  $1, $2, skip     # I-type: compares 5 and 12, offset = 1
        j    0x40             # J-type: target address 0x40
skip:   nop
