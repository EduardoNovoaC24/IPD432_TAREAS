# Explicit invocation programs the connected matching FPGA. Refuses ambiguous targets.
# vivado -mode batch -source scripts/program.tcl -tclargs <top.bit>
if {$argc!=1} {error "Specify top.bit"}
set bitstream [file normalize [lindex $argv 0]]
if {![file exists $bitstream]} {error "Bitstream does not exist"}
open_hw_manager
connect_hw_server
set targets [get_hw_targets]
if {[llength $targets]!=1} {error "Connect exactly one board; detected targets: $targets"}
open_hw_target [lindex $targets 0]
set devices [get_hw_devices -filter {PART =~ xc7a100t*}]
if {[llength $devices]!=1} {error "Expected exactly one Artix-7 100T, found $devices"}
set device [lindex $devices 0]
current_hw_device $device
refresh_hw_device $device
set_property PROGRAM.FILE $bitstream $device
program_hw_devices $device
refresh_hw_device $device
puts "PROGRAMMED: $device"
close_hw_manager
