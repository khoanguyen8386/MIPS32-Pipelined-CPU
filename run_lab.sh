#!/bin/bash
# run_lab.sh - run the simulations of one lab:  ./run_lab.sh 5  or  ./run_lab.sh 13  or   ./run_lab.sh all
cd "$(dirname "$0")"
S="src/flopr.v src/flopenr.v src/floprc.v src/flopenrc.v src/mux2.v src/mux3.v src/adder.v src/sl2.v src/signext.v
   src/eqcmp.v src/regfile.v src/alu.v src/maindec.v src/aludec.v src/imem.v src/dmem.v"
G="python3 prog/mipsgold.py"
unit() { iverilog -g2005 -o sim/$1 tb/$1.v $S && vvp -n sim/$1 | grep -v "VCD info\|\$finish"; }
sys()  { # $1 = lab folder, $2 = define, $3 = program
         $G prog/$3.asm sim/$3 > /dev/null
         iverilog -g2005 -D$2 -o sim/sys_$2 tb/tb_lab.v $S src/controller.v src/top.v $4 \
           && vvp -n sim/sys_$2 +dir=sim/$3 +trace | grep -v "VCD info\|\$finish"; }
case "$1" in
  1)  unit tb_flops ;;
  2)  unit tb_mux; unit tb_misc ;;
  3)  unit tb_alu; unit tb_regfile ;;
  4)  unit tb_decoders; iverilog -g2005 -o sim/tb_controller tb/tb_controller.v $S src/controller.v && vvp -n sim/tb_controller | grep -v "VCD info\|\$finish" ;;
  5)  python3 prog/stage_expect.py lab5 prog/mipstest.asm sim/lab05 && iverilog -g2005 -o sim/l5 tb/tb_lab05_fetch.v $S steps/lab05_fetch/fetch.v && vvp -n sim/l5 | grep -v "VCD info\|\$finish" ;;
  6)  python3 prog/stage_expect.py lab6 prog/decode.asm sim/lab06 && iverilog -g2005 -o sim/l6 tb/tb_lab06_decode.v $S steps/lab06_decode/decode.v && vvp -n sim/l6 | grep -v "VCD info\|\$finish" ;;
  7)  python3 prog/stage_expect.py lab7 prog/decode.asm sim/lab07 && iverilog -g2005 -o sim/l7 tb/tb_lab07_execute.v $S steps/lab07_execute/execute.v && vvp -n sim/l7 | grep -v "VCD info\|\$finish" ;;
  8)  sys lab08 LAB8 nohazard "steps/lab08_memwb/datapath.v steps/lab08_memwb/mips.v"
      echo "--- the Lab 8 processor running forward.asm (expected to FAIL: no forwarding yet) ---"
      sys lab08 LAB8 forward "steps/lab08_memwb/datapath.v steps/lab08_memwb/mips.v" | grep -E "ERROR|PASS|FAIL" | head -6 ;;
  9)  sys lab09 LAB9 forward "steps/lab09_forward/datapath.v steps/lab09_forward/hazard.v steps/lab09_forward/mips.v"
      echo "--- the Lab 9 processor running loaduse.asm (expected to FAIL: no stall yet) ---"
      sys lab09 LAB9 loaduse "steps/lab09_forward/datapath.v steps/lab09_forward/hazard.v steps/lab09_forward/mips.v" | grep -E "ERROR|PASS|FAIL" | head -6 ;;
  10) sys lab10 LAB10 loaduse "steps/lab10_stall/datapath.v steps/lab10_stall/hazard.v steps/lab10_stall/mips.v"
      sys lab10 LAB10 forward "steps/lab10_stall/datapath.v steps/lab10_stall/hazard.v steps/lab10_stall/mips.v" | grep -E "PASS|FAIL"
      echo "--- the Lab 10 processor running mipstest.asm (expected to FAIL: no branches yet) ---"
      sys lab10 LAB10 mipstest "steps/lab10_stall/datapath.v steps/lab10_stall/hazard.v steps/lab10_stall/mips.v" | grep -E "ERROR|PASS|FAIL" | head -6 ;;
  11) iverilog -g2005 -o sim/tb_hazard tb/tb_hazard.v src/hazard.v && vvp -n sim/tb_hazard | grep -v "VCD info\|\$finish"
      sys lab11 LAB11 mipstest "src/datapath.v src/hazard.v src/mips.v"
      for p in forward loaduse t1_forward t2_lwstall t3_branch t4_program; do
        sys lab11 LAB11 $p "src/datapath.v src/hazard.v src/mips.v" | grep -E "PASS|FAIL"; done
      iverilog -g2005 -o sim/book tb/testbench.v $S src/controller.v src/hazard.v src/datapath.v src/mips.v src/top.v \
        && (cd prog && vvp -n ../sim/book | grep -v "VCD info\|\$finish") ;;
  12) ./lab12_faults.sh
      for t in top_de10lite top_basys3; do (cd fpga && verilator --lint-only -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM -Wno-SYNCASYNCNET \
        --top-module $t $t.v cpu_board.v mips_dbg.v datapath_dbg.v regfile_dbg.v dmem_dbg.v debounce.v hex7seg.v ../src/*.v) && echo "lint $t: no warnings"; done ;;
  13) B="fpga/cpu_board.v fpga/mips_dbg.v fpga/datapath_dbg.v fpga/regfile_dbg.v fpga/dmem_dbg.v fpga/debounce.v fpga/hex7seg.v"
      iverilog -g2005 -o sim/board tb/tb_cpu_board.v $B $S src/controller.v src/hazard.v \
        && vvp -n sim/board | grep -v "VCD info\|\$finish\|readmem" ;;
  all) for l in 1 2 3 4 5 6 7 8 9 10 11 12 13; do echo "================ Lab $l ================"; ./run_lab.sh $l; done ;;
  *) echo "usage: ./run_lab.sh <1..13|all>" ;;
esac
