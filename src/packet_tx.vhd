----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: packet_tx - Behavioral
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Packet transmitter. When start = '1' it reads the selected
--              packet from PACKET_ROM and sends it out one bit per clock
--              (MSB first) on tx_data, with tx_valid high for the whole frame.
--
--              Frame: | SOF | LEN | PAYLOAD | CRC_H | CRC_L |
--
--              While LEN and PAYLOAD bits go out, the same bits are fed into
--              the CRC engine, so the CRC is ready right after the last data
--              bit. The 16 CRC bits are then appended to the end of the frame.
--
-- Dependencies: crc_pkg.vhd, crc16_serial.vhd
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   Frame length = 8*(LEN + 4) bits.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.crc_pkg.all;

entity packet_tx is
    Port ( clk      : in  STD_LOGIC;
           rst      : in  STD_LOGIC;
           start    : in  STD_LOGIC;
           sel      : in  STD_LOGIC_VECTOR (1 downto 0);  -- which packet to send
           tx_data  : out STD_LOGIC;
           tx_valid : out STD_LOGIC;
           busy     : out STD_LOGIC);
end packet_tx;

architecture Behavioral of packet_tx is

    type state_t is (IDLE, SEND_SOF, SEND_DATA, SEND_CRC, FINISH);
    signal state : state_t := IDLE;

    signal pkt_sel  : integer range 0 to 3 := 0;
    signal shreg    : std_logic_vector(7 downto 0) := (others => '0');
    signal bit_cnt  : integer range 0 to 15 := 0;
    signal byte_idx : integer range 0 to MAX_BYTES := 0;  -- 0 = LEN byte, 1..LEN = payload

    signal crc_clear, crc_en : std_logic;
    signal crc_val           : std_logic_vector(15 downto 0);

begin

    -- CRC is held at 0xFFFF while idle, and only runs on LEN + PAYLOAD bits
    crc_clear <= '1' when state = IDLE      else '0';
    crc_en    <= '1' when state = SEND_DATA else '0';

    crc_unit : entity work.crc16_serial
        port map ( clk => clk, rst => rst, clear => crc_clear,
                   en  => crc_en, din => shreg(7), crc => crc_val );

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state    <= IDLE;
                tx_data  <= '0';
                tx_valid <= '0';
                bit_cnt  <= 0;
                byte_idx <= 0;
            else
                case state is

                    when IDLE =>
                        tx_data  <= '0';
                        tx_valid <= '0';
                        if start = '1' then
                            pkt_sel <= to_integer(unsigned(sel));
                            shreg   <= SOF_BYTE;
                            bit_cnt <= 0;
                            state   <= SEND_SOF;
                        end if;

                    when SEND_SOF =>
                        tx_data  <= shreg(7);
                        tx_valid <= '1';
                        shreg    <= shreg(6 downto 0) & '0';
                        if bit_cnt = 7 then
                            bit_cnt  <= 0;
                            byte_idx <= 0;
                            shreg    <= std_logic_vector(to_unsigned(PACKET_ROM(pkt_sel).len, 8));
                            state    <= SEND_DATA;
                        else
                            bit_cnt <= bit_cnt + 1;
                        end if;

                    when SEND_DATA =>
                        tx_data  <= shreg(7);
                        tx_valid <= '1';
                        shreg    <= shreg(6 downto 0) & '0';
                        if bit_cnt = 7 then
                            bit_cnt <= 0;
                            if byte_idx = PACKET_ROM(pkt_sel).len then
                                state <= SEND_CRC;            -- last payload byte done
                            else
                                shreg    <= PACKET_ROM(pkt_sel).data(byte_idx);
                                byte_idx <= byte_idx + 1;
                            end if;
                        else
                            bit_cnt <= bit_cnt + 1;
                        end if;

                    when SEND_CRC =>
                        -- CRC engine is paused here, so crc_val is stable
                        tx_data  <= crc_val(15 - bit_cnt);
                        tx_valid <= '1';
                        if bit_cnt = 15 then
                            bit_cnt <= 0;
                            state   <= FINISH;
                        else
                            bit_cnt <= bit_cnt + 1;
                        end if;

                    when FINISH =>
                        tx_data  <= '0';
                        tx_valid <= '0';
                        state    <= IDLE;

                end case;
            end if;
        end if;
    end process;

    busy <= '0' when state = IDLE else '1';

end Behavioral;
