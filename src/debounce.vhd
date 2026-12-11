----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: debounce - Behavioral
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Push-button debouncer with a one-clock pulse output.
--              The button is synchronized with 2 flip-flops, then it must
--              stay at the same level for CYCLES clocks before we accept it.
--              pulse = '1' for exactly one clock on each clean press.
--
-- Dependencies: none
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   CYCLES = 1_250_000 gives 10 ms at 125 MHz. Testbench uses a small value.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity debounce is
    Generic ( CYCLES : integer := 1_250_000 );
    Port ( clk    : in  STD_LOGIC;
           btn_in : in  STD_LOGIC;
           pulse  : out STD_LOGIC);
end debounce;

architecture Behavioral of debounce is
    signal sync0, sync1 : std_logic := '0';
    signal stable       : std_logic := '0';
    signal stable_d     : std_logic := '0';
    signal count        : integer range 0 to CYCLES := 0;
begin

    process(clk)
    begin
        if rising_edge(clk) then
            sync0 <= btn_in;
            sync1 <= sync0;

            if sync1 = stable then
                count <= 0;                   -- no change, nothing to do
            elsif count = CYCLES - 1 then
                stable <= sync1;              -- held long enough, accept it
                count  <= 0;
            else
                count <= count + 1;
            end if;

            stable_d <= stable;
        end if;
    end process;

    pulse <= stable and not stable_d;         -- rising edge only

end Behavioral;
