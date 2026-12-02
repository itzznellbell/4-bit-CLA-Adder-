# 4-bit CLA and SIMD 8-bit adder (TSMC 180 nm)

VLSI Design course project, IIIT Hyderabad, Monsoon 2026.
Neil Anthony, 2025112005. VDD = 1.8 V, lambda = 0.09 um.

A 4-bit carry look-ahead adder between input and output flip-flops (Part I), an 8-bit adder
made of two of them that can be split into 2 x 4-bit with a mode bit (Part II), and the same
two designs in Verilog for the Boolean Board (Part III).

## Folders

| folder | what is in it |
|---|---|
| `spice/` | Part I pre-layout: 4-bit CLA gate library, netlist, function / delay / power / sizing decks |
| `spice_flops_simd/` | pre-layout flip-flop (TSPC) timing, registered CLA, and the 8-bit SIMD adder decks |
| `magic/` | Magic layouts (`.mag`), extracted netlists (`.ext`, `_x.cir`), post-layout test decks, pictures |
| `verilog/` | RTL, testbenches, FPGA top files, pin constraints, Vivado scripts |

Each `.cir` deck includes its netlists with a relative path, so run it from inside its own folder.

## Running

```
cd spice
ngspice -b cla_function.cir        # 512/512 combinations
ngspice -b cla_delay.cir

cd ../spice_flops_simd
ngspice -b dff_function.cir

cd ../magic
ngspice -b post_cla_function.cir   # post-layout, extracted from the .mag files
ngspice -b post_cla_delay.cir

cd ../verilog
iverilog -o cla cla_4bit_tb.v cla_4bit.v && vvp cla
iverilog -o simd simd_adder_8bit_tb.v simd_adder_8bit.v cla_4bit.v && vvp simd
```

Layouts open with `magic -T SCN6M_DEEP.09.tech27 core.mag` from inside `magic/`.

## Results

| | schematic | post-layout |
|---|---|---|
| tpd,max | 655 ps | 804 ps |
| fmax | 1.121 GHz | 0.928 GHz |
| power | 3114 uW | 3077 uW |

SIMD gating penalty (post-layout): +83 ps / +118 ps delay, +3.4 % power in mode 0.

## FPGA

Simulated and synthesised for the Boolean Board (XC7S50). Hardware result: (fill in).
