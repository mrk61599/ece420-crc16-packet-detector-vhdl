----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: crc_packet_top - Structural
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Top level for the Zybo Z7-10.
--              TX --> fault injector (channel) --> RX, all at 125 MHz.
--
--              Board controls:
--                BTN0     = reset
--                BTN1     = send one packet
--                SW3..SW2 = packet select (0-3)
--                SW1..SW0 = fault mode (00 none, 01 1-bit, 10 2-bit, 11 burst)
--              LEDs (stay latched until the next packet):
--                LD0 = packet was sent and checked
--                LD1 = CRC PASS (packet OK)
--                LD2 = CRC FAIL (error detected)
--                LD3 = a fault was injected into this packet
--              Pmod JE1/JE2 = serial data/valid after the channel, so the
--              frame can be probed with a logic analyzer.
--
-- Dependencies: crc_pkg, crc16_serial, packet_tx, fault_injector,
--               packet_rx, debounce
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   DEBOUNCE_CYCLES is set small in the testbench to keep simulation short.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity crc_packet_top is
    Generic ( DEBOUNCE_CYCLES : integer := 1_250_000 );
    Port ( sysclk    : in  STD_LOGIC;
           btn       : in  STD_LOGIC_VECTOR (1 downto 0);
           sw        : in  STD_LOGIC_VECTOR (3 downto 0);
           led       : out STD_LOGIC_VECTOR (3 downto 0);
           ser_data  : out STD_LOGIC;
           ser_valid : out STD_LOGIC);
end crc_packet_top;

architecture Structural of crc_packet_top is
    signal rst_s0, rst      : std_logic := '0';
    signal send_pulse       : std_logic;
    signal tx_data, tx_vld  : std_logic;
    signal ch_data, ch_vld  : std_logic;
    signal tx_busy          : std_logic;
    signal injected         : std_logic;
    signal rx_done, rx_ok   : std_logic;
    signal rx_residue       : std_logic_vector(15 downto 0);
    signal led_reg          : std_logic_vector(3 downto 0) := (others => '0');
begin

    -- reset button synchronizer
    process(sysclk)
    begin
        if rising_edge(sysclk) then
            rst_s0 <= btn(0);
            rst    <= rst_s0;
        end if;
    end process;

    send_btn : entity work.debounce
        generic map ( CYCLES => DEBOUNCE_CYCLES )
        port map ( clk => sysclk, btn_in => btn(1), pulse => send_pulse );

    transmitter : entity work.packet_tx
        port map ( clk => sysclk, rst => rst, start => send_pulse,
                   sel => sw(3 downto 2), tx_data => tx_data,
                   tx_valid => tx_vld, busy => tx_busy );

    channel : entity work.fault_injector
        port map ( clk => sysclk, rst => rst, mode => sw(1 downto 0),
                   din => tx_data, vin => tx_vld,
                   dout => ch_data, vout => ch_vld, injected => injected );

    receiver : entity work.packet_rx
        port map ( clk => sysclk, rst => rst, rx_data => ch_data,
                   rx_valid => ch_vld, done => rx_done,
                   frame_ok => rx_ok, residue => rx_residue );

    -- LED status register
    process(sysclk)
    begin
        if rising_edge(sysclk) then
            if rst = '1' then
                led_reg <= (others => '0');
            elsif send_pulse = '1' and tx_busy = '0' then
                led_reg <= (others => '0');      -- clear old result
            elsif rx_done = '1' then
                led_reg(0) <= '1';
                led_reg(1) <= rx_ok;
                led_reg(2) <= not rx_ok;
                led_reg(3) <= injected;
            end if;
        end if;
    end process;

    led       <= led_reg;
    ser_data  <= ch_data;
    ser_valid <= ch_vld;

end Structural;
