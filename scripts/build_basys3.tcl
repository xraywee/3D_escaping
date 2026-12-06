# Run from a build directory: vivado -mode batch -source <repo>/scripts/build_basys3.tcl
set root [file dirname [file dirname [file normalize [info script]]]]
set out [expr {[llength $argv] ? [file normalize [lindex $argv 0]] : [pwd]}]
file mkdir $out

read_verilog -sv [glob -directory [file join $root rtl] */*.sv]
read_xdc [file join $root constraints basys3.xdc]

synth_design -top room404_top -part xc7a35tcpg236-1
report_utilization -file [file join $out synth_utilization.rpt]

opt_design
place_design
route_design
report_utilization -file [file join $out utilization.rpt]
report_timing_summary -report_unconstrained -file [file join $out timing.rpt]
report_drc -file [file join $out drc.rpt]

set setup_path [get_timing_paths -delay_type max -max_paths 1]
set hold_path [get_timing_paths -delay_type min -max_paths 1]
if {[llength $setup_path] != 1 || [llength $hold_path] != 1} {
    error "Expected constrained setup and hold paths"
}
set setup_slack [get_property SLACK $setup_path]
set hold_slack [get_property SLACK $hold_path]
puts "ROOM404 routed WNS=$setup_slack WHS=$hold_slack"
if {$setup_slack < 0 || $hold_slack < 0} {
    error "ROOM404 routed timing failed"
}
write_bitstream -force [file join $out room404_top.bit]
