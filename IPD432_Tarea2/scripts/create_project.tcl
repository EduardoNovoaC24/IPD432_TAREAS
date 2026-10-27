# vivado -mode batch -source scripts/create_project.tcl -tclargs BUILD_DIR [debug|cordic]
set root [file normalize [file join [file dirname [info script]] ..]]
if {$argc<1||$argc>2} {error "Specify build directory and optionally debug or cordic"}
set mode final
if {$argc==2} {set mode [lindex $argv 1]}
if {$mode ni {final debug cordic}} {error "Invalid build mode"}
create_project ipd432_final [file normalize [lindex $argv 0]] -part xc7a100tcsg324-1
set_property target_language Verilog [current_project]
add_files [file join $root rtl protocol_pkg.sv]
foreach file [glob [file join $root rtl *.sv]] {if {[file tail $file] ne "protocol_pkg.sv"} {add_files $file}}
add_files -fileset constrs_1 [file join $root constraints Nexys-A7-100T.xdc]
set_property top top [current_fileset]
# XCI are the primary reconstruction inputs. Import copies them into BUILD_DIR.
foreach file [glob [file join $root ip * *.xci]] {import_ip -files $file}
set_property generic {CLK_HZ=100000000 DEBUG_ILA=0 USE_CORDIC=0} [current_fileset]
if {$mode eq "debug"} {
  create_ip -name ila -vendor xilinx.com -library ip -module_name ila_latency
  set_property -dict [list CONFIG.C_NUM_OF_PROBES {4} CONFIG.C_DATA_DEPTH {8192} CONFIG.C_PROBE0_WIDTH {1} CONFIG.C_PROBE1_WIDTH {1} CONFIG.C_PROBE2_WIDTH {32} CONFIG.C_PROBE3_WIDTH {32} CONFIG.C_INPUT_PIPE_STAGES {0}] [get_ips ila_latency]
  set_property generic {CLK_HZ=100000000 DEBUG_ILA=1 USE_CORDIC=0} [current_fileset]
}
if {$mode eq "cordic"} {
  import_ip -files [file join $root validation cordic_reference cordic_reference.xci]
  set_property generic {CLK_HZ=100000000 DEBUG_ILA=0 USE_CORDIC=1} [current_fileset]
}
generate_target all [get_ips]
add_files -fileset sim_1 [glob [file join $root sim tb_*.sv]]
set_property top tb_integration [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "PROJECT_CREATED: [get_property PART [current_project]], mode=$mode"
close_project
