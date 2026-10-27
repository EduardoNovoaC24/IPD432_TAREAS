# vivado -mode batch -source scripts/build.tcl -tclargs <project.xpr>
if {$argc!=1} {error "Specify project.xpr"}
open_project [lindex $argv 0]
if {[get_property NEEDS_REFRESH [get_runs synth_1]]} {reset_run synth_1}
if {[get_property NEEDS_REFRESH [get_runs impl_1]]} {reset_run impl_1}
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "Synthesis failed"}
launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "Implementation failed"}
open_run impl_1
report_timing_summary -file [file join [get_property DIRECTORY [get_runs impl_1]] timing_summary.txt]
report_drc -file [file join [get_property DIRECTORY [get_runs impl_1]] drc.txt]
report_utilization -hierarchical -file [file join [get_property DIRECTORY [get_runs impl_1]] utilization.txt]
report_timing -max_paths 10 -path_type full_clock_expanded -file [file join [get_property DIRECTORY [get_runs impl_1]] critical_paths.txt]
report_clocks -file [file join [get_property DIRECTORY [get_runs impl_1]] clocks.txt]
if {[get_property SLACK [get_timing_paths -delay_type max -max_paths 1]] < 0} {error "Timing failed"}
close_project
