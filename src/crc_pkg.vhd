----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: crc_pkg - package
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Shared constants for the whole project: CRC-16/CCITT settings,
--              the packet start byte, and a small ROM of 4 test packets.
--              Also has a software-style CRC function that the testbench
--              uses as a "golden" reference model.
--
--              Packet (frame) format sent over the serial link:
--                | SOF (0x7E) | LEN | PAYLOAD (LEN bytes) | CRC_H | CRC_L |
--              CRC is calculated over LEN + PAYLOAD (not the SOF byte).
--
-- Dependencies: none
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   CRC-16/CCITT-FALSE: poly 0x1021, init 0xFFFF, MSB first, no final XOR.
--   Standard check value: CRC("123456789") = 0x29B1
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package crc_pkg is

    constant SOF_BYTE  : std_logic_vector(7 downto 0)  := x"7E";
    constant CRC_POLY  : std_logic_vector(15 downto 0) := x"1021";
    constant CRC_INIT  : std_logic_vector(15 downto 0) := x"FFFF";
    constant MAX_BYTES : integer := 8;   -- longest payload in the ROM

    type byte_array is array (0 to MAX_BYTES-1) of std_logic_vector(7 downto 0);

    type packet_t is record
        len  : integer range 1 to MAX_BYTES;
        data : byte_array;
    end record;

    type packet_rom_t is array (0 to 3) of packet_t;

    -- 4 test packets, picked with SW3..SW2 on the board
    constant PACKET_ROM : packet_rom_t := (
        0 => (len => 5, data => (x"48", x"45", x"4C", x"4C", x"4F", x"00", x"00", x"00")), -- "HELLO"
        1 => (len => 4, data => (x"43", x"53", x"55", x"4E", x"00", x"00", x"00", x"00")), -- "CSUN"
        2 => (len => 8, data => (x"DE", x"AD", x"BE", x"EF", x"01", x"02", x"03", x"04")), -- raw hex
        3 => (len => 6, data => (x"45", x"43", x"45", x"34", x"32", x"30", x"00", x"00"))  -- "ECE420"
    );

    -- Reference model: run one byte through the CRC (used by the testbench)
    function crc16_update_byte(crc_in : std_logic_vector(15 downto 0);
                               b      : std_logic_vector(7 downto 0))
                               return std_logic_vector;

end package crc_pkg;


package body crc_pkg is

    function crc16_update_byte(crc_in : std_logic_vector(15 downto 0);
                               b      : std_logic_vector(7 downto 0))
                               return std_logic_vector is
        variable c : std_logic_vector(15 downto 0) := crc_in;
    begin
        for i in 7 downto 0 loop            -- MSB first, same as the hardware
            if (c(15) xor b(i)) = '1' then
                c := (c(14 downto 0) & '0') xor CRC_POLY;
            else
                c := c(14 downto 0) & '0';
            end if;
        end loop;
        return c;
    end function;

end package body crc_pkg;
