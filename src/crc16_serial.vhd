----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: crc16_serial - Behavioral
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Bit-serial CRC-16/CCITT engine (a 16-bit LFSR).
--              Every clock with en = '1' it takes one input bit (MSB first).
--              The same block is used in the transmitter (to make the CRC)
--              and in the receiver (to check it).
--
-- Dependencies: crc_pkg.vhd
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   clear = '1' loads the starting value 0xFFFF.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.crc_pkg.all;

entity crc16_serial is
    Port ( clk   : in  STD_LOGIC;
           rst   : in  STD_LOGIC;
           clear : in  STD_LOGIC;
           en    : in  STD_LOGIC;
           din   : in  STD_LOGIC;
           crc   : out STD_LOGIC_VECTOR (15 downto 0));
end crc16_serial;

architecture Behavioral of crc16_serial is
    signal crc_reg : std_logic_vector(15 downto 0) := CRC_INIT;
begin

    process(clk)
        variable feedback : std_logic;
    begin
        if rising_edge(clk) then
            if rst = '1' or clear = '1' then
                crc_reg <= CRC_INIT;
            elsif en = '1' then
                feedback := crc_reg(15) xor din;
                if feedback = '1' then
                    crc_reg <= (crc_reg(14 downto 0) & '0') xor CRC_POLY;
                else
                    crc_reg <= crc_reg(14 downto 0) & '0';
                end if;
            end if;
        end if;
    end process;

    crc <= crc_reg;

end Behavioral;
