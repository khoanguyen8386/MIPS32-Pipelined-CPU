# MIPS32-Pipelined-CPU — 5-Stage Pipelined MIPS32 Processor on FPGA

[![RTL Simulation CI](https://github.com/khoanguyen8386/MIPS32-Pipelined-CPU/actions/workflows/ci-sim.yml/badge.svg)](https://github.com/khoanguyen8386/MIPS32-Pipelined-CPU/actions/workflows/ci-sim.yml)
![Verilog-2005](https://img.shields.io/badge/HDL-Verilog--2005-0F172A?style=flat-square)
![Target FPGA](https://img.shields.io/badge/FPGA-Terasic%20DE2--115%20(EP4CE115F29C7)-1D4ED8?style=flat-square)
![Fmax](https://img.shields.io/badge/Fmax-252.78%20MHz%20(Slow%2085C)-10B981?style=flat-square)
![Fault Coverage](https://img.shields.io/badge/Fault%20Coverage-9%2F9%20(100%25)-06B6D4?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-64748B?style=flat-square)

A synthesisable **5-stage pipelined 32-bit MIPS processor (`IF / ID / EX / MEM / WB`)** implemented in **Verilog-2005** with a complete **data & control hazard unit**, **Python golden ISA simulator**, **9/9 RTL fault-injection verification**, and **Intel Quartus Prime 20.1 Place-and-Route** on the **Terasic DE2-115 (`EP4CE115F29C7`)** FPGA.

---

## Key Engineering Highlights

* **Full 5-Stage Pipeline (`src/`):** `IF` (`imem`), `ID` (`regfile` negedge write + `eqcmp` early branch), `EX` (`alu` + 3:1 forwarding muxes), `MEM` (`dmem`), and `WB` (`MemtoReg` mux). Completes `mipstest` in **22 cycles** vs. **62 cycles** on the Multi-Cycle MIPS (**`2.82×` cycle speedup**).
* **Zero-Bubble Forwarding & Hazard Resolution (`src/hazard.v`):**
  * **EX Forwarding (`ForwardAE`, `ForwardBE`):** MEM (`2'b10`) prioritized over WB (`2'b01`) with `$0` hardwire protection.
  * **Load-Use Stall (`lwstall`):** Freezes `PC` & `IF/ID` (`StallF = StallD = 1`) and injects 1 NOP bubble (`FlushE = 1`).
  * **Early ID Branch + Decode Forwarding (`ForwardAD`, `ForwardBD`):** Resolves `beq` in Decode (1-cycle `FlushD` penalty) with `branchstall` handling ALU-in-EX and `lw`-in-MEM dependencies.
* **100% Fault-Injection Coverage (`9/9` Mutants Caught):** Verified against `prog/mipsgold.py` across 7 directed assembly suites, proving why single benchmarks miss subtle hazard bugs and how targeted tests catch every defect.
* **Terasic DE2-115 Hardware Debug Interface (`fpga/top_de2_115.v`):** Debounced single-step (`KEY[1]`), reset (`KEY[0]`), ~1.5 Hz auto-run (`SW[9]`), 8-way 32-bit inspection mux on `HEX7..HEX0`, and live hazard/forwarding flags on `LEDR[7:0]`.

---

## Microarchitecture — 5-Stage Pipeline (`IF / ID / EX / MEM / WB`)

```mermaid
flowchart LR
    IF["IF Stage<br/>PC, imem, +4"] -->|IF/ID| ID["ID Stage<br/>RegFile (negedge),<br/>eqcmp early branch"]
    ID -->|ID/EX| EX["EX Stage<br/>ALU + ForwardAE/BE<br/>3:1 Muxes"]
    EX -->|EX/MEM| MEM["MEM Stage<br/>dmem"]
    MEM -->|MEM/WB| WB["WB Stage<br/>MemtoReg Mux"]
    HZ["Hazard Unit<br/>ForwardAE/BE, ForwardAD/BD<br/>StallF, StallD, FlushD, FlushE"] -.-> IF & ID & EX
```

---

## Progressive Verification & Benchmark Results

| Stage / Suite | Scope & Testbenches | Verified Result |
| :--- | :--- | :--- |
| **Unit Building Blocks** | `tb_flops`, `tb_mux`, `tb_misc`, `tb_alu`, `tb_regfile`, `tb_decoders`, `tb_controller` | **All PASS (`0 errors`)** |
| **Incremental Pipeline Stages** | `steps/lab05_fetch`, `lab06_decode`, `lab07_execute` vs. `stage_expect.py` | **All PASS** |
| **Hazard Unit Verification** | `tb_hazard` (16 directed forwarding, load-use, branch stall & flush cases) | **`16 / 16` PASS** |
| **7 Full Assembly Programs** | `mipstest` (`13`), `forward` (`13`), `loaduse` (`18`), `t1_forward` (`14`), `t2_lwstall` (`18`), `t3_branch` (`19`), `t4_program` (`52` writes/stores) | **`7 / 7` PASS** • Textbook TB: **`Simulation succeeded (cycle 22)`** |
| **FPGA Board Wrapper** | `tb_cpu_board` (26 single-step cycles on `cpu_board.v`) | `Mem[84] = 7`, `cycles = 26`, `done = 1` → **PASS** |

### RTL Fault-Injection Matrix (`lab12_faults.sh` — `9/9` Caught)
| ID | Injected RTL Defect | `mipstest` | `forward` | `loaduse` | `t1_fwd` | `t2_lwstall` | `t3_branch` | `t4_prog` |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| — | **Clean Reference Design** | pass | pass | pass | pass | pass | pass | pass |
| **F1** | `ForwardAE`: WB prioritized before MEM | pass | **FAIL** | pass | **FAIL** | pass | pass | pass |
| **F2** | Missing `(rtE != 0)` guard in `ForwardBE` | pass | pass | pass | **FAIL** | pass | pass | pass |
| **F3** | `lwstall` omits `MemtoRegE` check | **FAIL** | **FAIL** | **FAIL** | **FAIL** | **FAIL** | **FAIL** | **FAIL** |
| **F4** | Missing `FlushE` on stall | pass | pass | **FAIL** | pass | **FAIL** | pass | **FAIL** |
| **F5** | Branch stall ignores load in MEM | pass | pass | pass | pass | **FAIL** | pass | pass |
| **F6** | Missing `ForwardAD` | **FAIL** | pass | pass | pass | pass | **FAIL** | **FAIL** |
| **F7** | `FlushD` only for branches (not jumps) | **FAIL** | pass | pass | pass | pass | **FAIL** | **FAIL** |
| **F8** | Register file writes on rising edge | **FAIL** | **FAIL** | pass | pass | **FAIL** | **FAIL** | **FAIL** |
| **F9** | `flopenrc`: clear priority over enable inverted | pass | pass | pass | pass | **FAIL** | **FAIL** | **FAIL** |

---

## Quartus Prime 20.1 Synthesis & Timing (Terasic DE2-115 — `EP4CE115F29C7`)

Project: [`quartus/lab7.qpf`](quartus/lab7.qpf) (revision `lab7_de2_115`, top-level [`fpga/top_de2_115.v`](fpga/top_de2_115.v), constraints [`quartus/de2_115.sdc`](quartus/de2_115.sdc))

| Quartus Prime 20.1 Metric | Measured Value (`EP4CE115F29C7`) |
| :--- | :--- |
| **Total Logic Elements (LEs)** | **`4,594 / 114,480` (4%)** (`3,779` LUTs / `2,972` dedicated registers) |
| **Total Memory Bits (M9K)** | **`0 / 3,981,312` (0%)** (Pure flip-flop synthesis via `(* ramstyle = "logic" *)` + `AUTO_RAM_RECOGNITION OFF` to eliminate Cyclone IV dual-clock M9K read-during-write hazard on `negedge` `regfile_dbg` & `dmem_dbg`) |
| **Total I/O Pins** | **`106 / 529` (20%)** (`HEX7..HEX0` 32-bit, `LEDR[17:0]`, `LEDG[8:0]`, `SW[17:0]`, `KEY[3:0]`) |
| **Fmax (`clk50`, Slow 1200mV 85°C)** | **`252.78 MHz`** (Restricted `250.0 MHz` due to max I/O toggle rate) |
| **Setup / Hold Slack (Slow 85°C)** | **`+16.044 ns` / `+0.404 ns`** (`TNS = 0.000 ns`) |
| **Setup / Hold Slack (Slow 0°C / Fast 0°C)** | Slow 0°C: `+16.391 ns` / `+0.356 ns` • Fast 0°C: `+17.981 ns` / `+0.184 ns` |

---

## Simulation, Fault-Injection & Synthesis Evidence

### Quartus Prime 20.1 Implementation (DE2-115)
![Quartus Flow Summary](assets/flow_summary_de2_115.png)
*Figure 1: Quartus Prime 20.1 Flow Summary (`2,969 LEs (3%)`, `1,983 registers`, `4,096 memory bits`, `106 pins`).*

![Fmax Summary](assets/fmax_237mhz.png)
*Figure 2: Timing Analyzer Slow 1200mV 85°C Fmax Summary (`237.14 MHz` on `clk50`).*

![RTL Viewer](assets/rtl_viewer_de2_115.png)
*Figure 3: Top-level RTL Viewer (`top_de2_115` → `cpu_board`, 8× `hex7seg` decoders, `LEDR[17:0]`, `LEDG[8:0]`).*

![Pin Planner](assets/pin_planner_de2_115.png)
*Figure 4: Cyclone IV E `EP4CE115F29C7` Pin Planner (`CLOCK_50 = PIN_Y2`, `HEX0..7`).*

### RTL Simulation & Fault-Injection Waveforms
![t1_forward Waveform](assets/t1_forward_wave.png)
*Figure 5: GTKWave waveform of `t1_forward` (`nexp = 0x0E = 14`, `errors = 0`, zero-stall forwarding).*

![mipstest Waveform](assets/mipstest_wave.png)
*Figure 6: GTKWave waveform of complete `mipstest` execution (`nexp = 0x0D = 13`, `errors = 0`, `Mem[84] = 7`).*

![Hazard & 7/7 Benchmark Pass](assets/7suites_pass_trace2.png)
*Figure 7: Terminal verification — all 7/7 directed benchmarks PASS and textbook testbench succeeds at cycle 22.*

![9/9 Fault Matrix](assets/fault_matrix_f1_f9.png)
*Figure 8: Automated `9/9` fault-injection matrix (`F1–F9`) across all 7 assembly suites.*

![Board Wrapper Simulation](assets/tb_cpu_board_trace.png)
*Figure 9: `tb_cpu_board` 26-step cycle-by-cycle trace (`Mem[84] = 00000007`, `done = 1 -> PASS`).*

> **Hardware Verification Status:** RTL simulation, `9/9` fault injection, and Quartus Prime 20.1 DE2-115 bitstream verified. *Physical DE2-115 board demonstration photos will be added to `assets/` in the next hardware session.*

---

## Repository Structure

```text
MIPS32-Pipelined-CPU/
├── .github/workflows/ci-sim.yml   # Automated Icarus Verilog + 9-fault CI
├── src/                           # 21 core 5-stage Pipelined MIPS RTL modules
├── steps/                         # 6 incremental pipeline stages (lab05 -> lab10)
├── fpga/                          # top_de2_115.v, cpu_board.v, *_dbg.v, DE10-Lite & Basys 3
├── quartus/                       # Quartus Prime 20.1 DE2-115 project (lab7.qpf, QSF, SDC, hex)
├── prog/                          # 8 ASM tests + Python golden model (mipsgold.py)
├── tb/                            # 15 unit, stage, hazard & board testbenches
├── assets/                        # 12 Quartus, GTKWave & terminal screenshots
├── run_lab.sh                     # Simulation runner (Steps 1-13)
└── lab12_faults.sh                # 9-fault RTL mutation testing script
```

---

## How to Reproduce

```bash
# 1. Run complete processor + 7 benchmarks + hazard unit (16/16)
bash run_lab.sh 11

# 2. Run 9-fault RTL mutation matrix
bash lab12_faults.sh

# 3. Run FPGA board wrapper simulation
bash run_lab.sh 13

# 4. Synthesize for Terasic DE2-115
# Open quartus/lab7.qpf in Quartus Prime 20.1 (revision: lab7_de2_115)
```

---

## Future Roadmap

* [ ] Add physical Terasic DE2-115 board demonstration photos/GIFs to `assets/`.
* [ ] Add 2-bit saturating-counter Dynamic Branch Predictor (BHT/BTB) to reduce `FlushD` penalty.
* [ ] Integrate Direct-Mapped L1 Instruction & Data Cache with stall controller.

---

## Author

* **Lương Khúc Khoa Nguyên** (`ITITIU24039`) — School of Computer Science & Engineering, International University (VNU-HCM)
