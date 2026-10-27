# Read-only inventory; does not program a device.
open_hw_manager
connect_hw_server
foreach target [get_hw_targets] {
  puts "HW_TARGET: $target"
  open_hw_target $target
  foreach device [get_hw_devices] {puts "HW_DEVICE: $device PART=[get_property PART $device]"}
  close_hw_target
}
close_hw_manager
