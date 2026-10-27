if {$argc!=1} {error "Specify project.xpr"}
open_project [lindex $argv 0]
set_property xsim.simulate.runtime all [get_filesets sim_1]
foreach test {tb_bram tb_processing tb_display tb_integration} {
  set_property top $test [get_filesets sim_1]
  launch_simulation -simset sim_1 -mode behavioral
  set log [file join [get_property DIRECTORY [current_project]] ipd432_final.sim sim_1 behav xsim simulate.log]
  set stream [open $log r]; set contents [read $stream]; close $stream
  if {![string match "*PASS *" $contents] || [string match "*Fatal:*" $contents]} {error "Simulation $test failed; inspect $log"}
  file copy -force $log [file join [get_property DIRECTORY [current_project]] ${test}_real_ip.log]
  close_sim
}
close_project
