# Combinational-only synthesis of the bare adders (no board pins): how many LUTs and what logic delay.
# Usage: vivado -mode batch -source vivado_synth.tcl
set part xc7s50csga324-1
read_verilog {cla_4bit.v cla_4bit_reg.v simd_adder_8bit.v}
foreach top {cla_4bit simd_adder_8bit} {
    synth_design -top $top -part $part -mode out_of_context
    report_utilization -file util_$top.rpt
    # no clock here, so give the path a generous limit just to get it reported
    set_max_delay -from [all_inputs] -to [all_outputs] 10.0
    report_timing -from [all_inputs] -to [all_outputs] -max_paths 3 -file timing_$top.rpt
}
