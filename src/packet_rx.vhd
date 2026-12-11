----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: packet_rx - Behavioral
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Packet receiver / error checker.
--              - The first 8 bits of a frame are checked against SOF (0x7E).
--              - Every bit after that (LEN, PAYLOAD and the received CRC) goes
--                through the same CRC-16 engine as the transmitter.
--              - Trick: if you run the CRC over the message AND its own CRC,
--                the result (residue) is 0x0000 when nothing was corrupted.
--              When rx_valid drops (end of frame), done pulses for one clock
--              and frame_ok shows the result.
--
-- Dependencies: crc_pkg.vhd, crc16_serial.vhd
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   Frame is also rejected if SOF is wrong or the length is not whole bytes.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.crc_pkg.all;

entity packet_rx is
    Port ( clk      : in  STD_LOGIC;
           rst      : in  STD_LOGIC;
           rx_data  : in  STD_LOGIC;
           rx_valid : in  STD_LOGIC;
           done     : out STD_LOGIC;
           frame_ok : out STD_LOGIC;
           residue  : out STD_LOGIC_VECTOR (15 downto 0));
end packet_rx;

architecture Behavioral of packet_rx is
    constant MIN_BITS : integer := 40;   -- SOF + LEN + 1 payload byte + CRC

    signal valid_d   : std_logic := '0';
    signal bit_cnt   : integer range 0 to 255 := 0;
    signal sof_reg   : std_logic_vector(7 downto 0) := (others => '0');
    signal crc_clear : std_logic;
    signal crc_en    : std_logic;
    signal crc_val   : std_logic_vector(15 downto 0);
begin

    -- reset the CRC between frames (but not on the cycle we check it)
    crc_clear <= '1' when rx_valid = '0' and valid_d = '0' else '0';
    -- skip the 8 SOF bits, CRC everything else
    crc_en    <= '1' when rx_valid = '1' and bit_cnt >= 8 else '0';

    crc_unit : entity work.crc16_serial
        port map ( clk => clk, rst => rst, clear => crc_clear,
                   en  => crc_en, din => rx_data, crc => crc_val );

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                valid_d  <= '0';
                bit_cnt  <= 0;
                sof_reg  <= (others => '0');
                done     <= '0';
                frame_ok <= '0';
            else
                valid_d <= rx_valid;
                done    <= '0';

                if rx_valid = '1' then
                    if bit_cnt < 8 then
                        sof_reg <= sof_reg(6 downto 0) & rx_data;
                    end if;
                    bit_cnt <= bit_cnt + 1;

                elsif valid_d = '1' then          -- falling edge = end of frame
                    done <= '1';
                    if sof_reg = SOF_BYTE and crc_val = x"0000" and
                       bit_cnt >= MIN_BITS and (bit_cnt mod 8) = 0 then
                        frame_ok <= '1';
                    else
                        frame_ok <= '0';
                    end if;
                    bit_cnt <= 0;
                end if;
            end if;
        end if;
    end process;

    residue <= crc_val;

end Behavioral;
