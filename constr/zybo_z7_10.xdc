##################################################################################
## Company: California State University, Northridge - ECE 420
## Engineer: Meetkumar Kapadiya
##
## Create Date: 12/10/2026
## Design Name: CRC-16 Data Packet Error Detector
## Module Name: zybo_z7_10.xdc - constraints
## Project Name: CRC16_Packet_Detector
## Target Devices: Zybo Z7-10 (xc7z010clg400-1)
## Tool Versions: Vivado 2024.2
## Description: Pin and clock constraints for crc_packet_top.
##              Pins taken from the Digilent Zybo-Z7-Master.xdc.
##
## Revision:
## Revision 0.01 - File Created
##################################################################################

## 125 MHz system clock
set_property -dict { PACKAGE_PIN K17 IOSTANDARD LVCMOS33 } [get_ports { sysclk }];
create_clock -add -name sys_clk_pin -period 8.00 -waveform {0 4} [get_ports { sysclk }];

## Switches: SW1..SW0 = fault mode, SW3..SW2 = packet select
set_property -dict { PACKAGE_PIN G15 IOSTANDARD LVCMOS33 } [get_ports { sw[0] }];
set_property -dict { PACKAGE_PIN P15 IOSTANDARD LVCMOS33 } [get_ports { sw[1] }];
set_property -dict { PACKAGE_PIN W13 IOSTANDARD LVCMOS33 } [get_ports { sw[2] }];
set_property -dict { PACKAGE_PIN T16 IOSTANDARD LVCMOS33 } [get_ports { sw[3] }];

## Buttons: BTN0 = reset, BTN1 = send packet
set_property -dict { PACKAGE_PIN K18 IOSTANDARD LVCMOS33 } [get_ports { btn[0] }];
set_property -dict { PACKAGE_PIN P16 IOSTANDARD LVCMOS33 } [get_ports { btn[1] }];

## LEDs: LD0 = sent, LD1 = CRC pass, LD2 = CRC fail, LD3 = fault injected
set_property -dict { PACKAGE_PIN M14 IOSTANDARD LVCMOS33 } [get_ports { led[0] }];
set_property -dict { PACKAGE_PIN M15 IOSTANDARD LVCMOS33 } [get_ports { led[1] }];
set_property -dict { PACKAGE_PIN G14 IOSTANDARD LVCMOS33 } [get_ports { led[2] }];
set_property -dict { PACKAGE_PIN D18 IOSTANDARD LVCMOS33 } [get_ports { led[3] }];

## Pmod JE: serial link after the channel (for logic analyzer probing)
set_property -dict { PACKAGE_PIN V12 IOSTANDARD LVCMOS33 } [get_ports { ser_data }];   # JE1
set_property -dict { PACKAGE_PIN W16 IOSTANDARD LVCMOS33 } [get_ports { ser_valid }];  # JE2
