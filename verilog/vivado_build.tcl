# Vivado batch flow.  Usage (in this folder):  vivado -mode batch -source vivado_build.tcl -tclargs cla
#                                              vivado -mode batch -source vivado_build.tcl -tclargs simd
set which [lindex $argv 0]
if {$which eq "cla"}  { set top fpga_cla_top }  elseif {$which eq "simd"} { set top fpga_simd_top } else { error "argument must be cla or simd" }
set part xc7s50csga324-1
read_verilog {fpga_common.v cla_4bit.v cla_4bit_reg.v simd_adder_8bit.v fpga_cla_top.v fpga_simd_top.v}
read_xdc boolean_board.xdc
synth_design -top $top -part $part
report_utilization    -file util_${which}_synth.rpt
opt_design
place_design
route_design
report_utilization    -file util_${which}.rpt
report_timing_summary -file timing_${which}.rpt
report_power          -file power_${which}.rpt
write_bitstream -force ${top}.bit
puts "DONE: ${top}.bit written"
