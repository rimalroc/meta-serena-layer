if {$argc != 2} {
    error "Expected the staged Vivado project and the XSA output path"
}
if {[version -short] ne "2025.2"} {
    error "Use Vivado 2025.2 for the Mars XSA"
}
set part xczu2cg-sbva484-1-e
if {[llength [get_parts -quiet $part]] != 1} {
    error "Vivado device support is missing for $part"
}

set project [lindex $argv 0]
set xsa [lindex $argv 1]
open_project $project
if {[get_property PART [current_project]] ne $part} {
    error "The existing project targets a different part"
}
upgrade_project
update_ip_catalog
set bd [get_files */Mars_XU3.bd]
if {[llength $bd] != 1} {
    error "The existing project must contain the Mars_XU3 block design"
}
open_bd_design $bd
set ips [get_ips -quiet -filter {IS_LOCKED == 1}]
if {[llength $ips]} {
    upgrade_ip $ips
}
if {[get_property VLNV [get_bd_cells myaccip_0]] ne "cern.ch:user:myaccip:2.0"} {
    error "The staged design must retain its existing myaccip 2.0 cell"
}
validate_bd_design
save_bd_design
generate_target all $bd
update_compile_order -fileset sources_1

set synthesis [get_runs synth_1]
set_property AUTO_INCREMENTAL_CHECKPOINT 0 $synthesis
set_property INCREMENTAL_CHECKPOINT {} $synthesis
reset_runs synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_runs impl_1
set status [get_property STATUS [get_runs impl_1]]
if {![string match "write_bitstream Complete*" $status]} {
    error "Mars implementation did not complete: $status"
}
open_run impl_1
report_timing_summary -file mars-xu3-st3-timing.rpt
write_hw_platform -fixed -include_bit -file $xsa
if {![file exists $xsa] || [file size $xsa] == 0} {
    error "Vivado did not produce an XSA"
}
close_project
