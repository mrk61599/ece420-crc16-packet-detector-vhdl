----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: fault_injector - Behavioral
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Models a noisy channel between TX and RX. It counts the bits
--              of each frame and flips (XORs) chosen bits based on mode:
--                mode "00" : no fault (clean channel)
--                mode "01" : single-bit error  (bit 20)
--                mode "10" : double-bit error  (bits 20 and 33)
--                mode "11" : 8-bit burst error (bits 20 to 27)
--              All flipped bits land inside the payload for every packet.
--              'injected' goes high if this frame was corrupted.
--
-- Dependencies: none
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   Adds one clock of delay to the serial link (outputs are registered).
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity fault_injector is
    Port ( clk      : in  STD_LOGIC;
           rst      : in  STD_LOGIC;
           mode     : in  STD_LOGIC_VECTOR (1 downto 0);
           din      : in  STD_LOGIC;
           vin      : in  STD_LOGIC;
           dout     : out STD_LOGIC;
           vout     : out STD_LOGIC;
           injected : out STD_LOGIC);
end fault_injector;

architecture Behavioral of fault_injector is
    constant POS_A : integer := 20;   -- 5th bit of payload byte 0
    constant POS_B : integer := 33;   -- 2nd bit of payload byte 2

    signal bit_pos  : integer range 0 to 255 := 0;
    signal flip     : std_logic;
    signal inj_flag : std_logic := '0';
begin

    -- decide if the current bit should be flipped
    flip <= '0' when vin = '0' else
            '1' when mode = "01" and bit_pos = POS_A else
            '1' when mode = "10" and (bit_pos = POS_A or bit_pos = POS_B) else
            '1' when mode = "11" and (bit_pos >= POS_A and bit_pos <= POS_A + 7) else
            '0';

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                bit_pos  <= 0;
                dout     <= '0';
                vout     <= '0';
                inj_flag <= '0';
            else
                dout <= din xor flip;
                vout <= vin;

                if vin = '1' then
                    bit_pos <= bit_pos + 1;
                    if bit_pos = 0 then
                        inj_flag <= flip;          -- new frame, reset the flag
                    elsif flip = '1' then
                        inj_flag <= '1';
                    end if;
                else
                    bit_pos <= 0;
                end if;
            end if;
        end if;
    end process;

    injected <= inj_flag;

end Behavioral;
