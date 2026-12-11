##################################################################################
## Engineer: Meetkumar Kapadiya
## Project Name: CRC16_Packet_Detector
## Description: Optional shortcut. Rebuilds the whole Vivado project from the
##              source files. In Vivado: Tools > Run Tcl Script... and pick this
##              file (it must sit next to the src, sim and constr folders).
##################################################################################

set here [file dirname [file normalize [info script]]]

create_project CRC16_Packet_Detector $here/vivado -part xc7z010clg400-1 -force

# import_files = add + copy into the project, so the archive is self-contained
import_files -fileset sources_1 -force [glob $here/src/*.vhd]
import_files -fileset constrs_1 -force $here/constr/zybo_z7_10.xdc
import_files -fileset sim_1     -force $here/sim/tb_crc_packet.vhd

# compile every VHDL file (design + testbench) as VHDL-2008
set_property file_type {VHDL 2008} [get_files *.vhd]

set_property top crc_packet_top [get_filesets sources_1]
set_property top tb_crc_packet  [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {20us} -objects [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
