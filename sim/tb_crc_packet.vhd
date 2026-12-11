----------------------------------------------------------------------------------
-- Company: California State University, Northridge - ECE 420
-- Engineer: Meetkumar Kapadiya
--
-- Create Date: 12/10/2026
-- Design Name: CRC-16 Data Packet Error Detector
-- Module Name: tb_crc_packet - Behavioral
-- Project Name: CRC16_Packet_Detector
-- Target Devices: Zybo Z7-10 (xc7z010clg400-1)
-- Tool Versions: Vivado 2024.2
-- Description: Self-checking testbench for the full design.
--   Test 1: CRC engine known-answer test, CRC("123456789") must be 0x29B1.
--   Test 2: all 4 packets x all 4 fault modes (16 cases). For each case:
--           - capture the serial frame on ser_data/ser_valid
--           - compare it with a golden frame built from PACKET_ROM and the
--             reference CRC function -> number of flipped bits must be
--             exactly 0, 1, 2 or 8 (depending on the fault mode)
--           - check the LEDs: PASS for no fault, FAIL for any fault
--   Test 3: reset clears all LEDs.
--   Prints "ALL TESTS PASSED" at the end if nothing failed.
--
-- Dependencies: crc_pkg.vhd, crc_packet_top.vhd (and its submodules)
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--   Run with "run all" (the clock stops by itself at the end), about 14 us.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.crc_pkg.all;

entity tb_crc_packet is
end tb_crc_packet;

architecture Behavioral of tb_crc_packet is

    constant CLK_PERIOD : time := 8 ns;              -- 125 MHz like the board
    constant MAX_FRAME  : integer := 8 * (MAX_BYTES + 4);

    signal clk       : std_logic := '0';
    signal sim_done  : boolean := false;
    signal btn       : std_logic_vector(1 downto 0) := "00";
    signal sw        : std_logic_vector(3 downto 0) := "0000";
    signal led       : std_logic_vector(3 downto 0);
    signal ser_data  : std_logic;
    signal ser_valid : std_logic;

    -- frame captured by the monitor process
    signal cap_bits    : std_logic_vector(0 to MAX_FRAME-1) := (others => '0');
    signal cap_len     : integer := 0;
    signal frame_count : integer := 0;

    -- standalone CRC engine for the known-answer test
    signal kat_clear, kat_en, kat_din : std_logic := '0';
    signal kat_crc : std_logic_vector(15 downto 0);

    -- build the golden (error-free) frame for a packet
    procedure build_frame(sel : in integer;
                          bits : out std_logic_vector(0 to MAX_FRAME-1);
                          len  : out integer) is
        variable crc : std_logic_vector(15 downto 0) := CRC_INIT;
        variable b   : std_logic_vector(7 downto 0);
        variable n   : integer := 0;
    begin
        bits := (others => '0');
        bits(0 to 7) := SOF_BYTE;
        n := 8;
        for i in 0 to PACKET_ROM(sel).len loop
            if i = 0 then
                b := std_logic_vector(to_unsigned(PACKET_ROM(sel).len, 8));
            else
                b := PACKET_ROM(sel).data(i-1);
            end if;
            crc := crc16_update_byte(crc, b);
            bits(n to n+7) := b;
            n := n + 8;
        end loop;
        bits(n to n+15) := crc;
        len := n + 16;
    end procedure;

begin

    -- clock stops when the test is done so "run all" finishes
    clk_proc : process
    begin
        while not sim_done loop
            clk <= '0'; wait for CLK_PERIOD/2;
            clk <= '1'; wait for CLK_PERIOD/2;
        end loop;
        wait;
    end process;

    dut : entity work.crc_packet_top
        generic map ( DEBOUNCE_CYCLES => 4 )
        port map ( sysclk => clk, btn => btn, sw => sw, led => led,
                   ser_data => ser_data, ser_valid => ser_valid );

    kat : entity work.crc16_serial
        port map ( clk => clk, rst => '0', clear => kat_clear,
                   en => kat_en, din => kat_din, crc => kat_crc );

    -- monitor: records every frame that appears on the serial link
    monitor : process
        variable bits : std_logic_vector(0 to MAX_FRAME-1);
        variable n    : integer;
    begin
        wait until ser_valid = '1';
        bits := (others => '0');
        n := 0;
        loop
            wait until falling_edge(clk);       -- sample in the middle of the bit
            exit when ser_valid = '0';
            if n < MAX_FRAME then
                bits(n) := ser_data;
            end if;
            n := n + 1;
        end loop;
        cap_bits    <= bits;
        cap_len     <= n;
        frame_count <= frame_count + 1;
    end process;

    stim : process
        constant KAT_MSG : string := "123456789";
        variable gold     : std_logic_vector(0 to MAX_FRAME-1);
        variable gold_len : integer;
        variable flips    : integer;
        variable exp_flip : integer;
        variable old_cnt  : integer;
        variable byte_v   : std_logic_vector(7 downto 0);
        variable errors   : integer := 0;
        variable exp_led  : std_logic_vector(3 downto 0);
    begin
        -- reset
        btn(0) <= '1';
        wait for 10 * CLK_PERIOD;
        btn(0) <= '0';
        wait for 5 * CLK_PERIOD;

        ------------------------------------------------------------------
        -- Test 1: CRC known-answer test
        ------------------------------------------------------------------
        wait until falling_edge(clk);
        kat_clear <= '1';
        wait until falling_edge(clk);
        kat_clear <= '0';
        kat_en    <= '1';
        for i in KAT_MSG'range loop
            byte_v := std_logic_vector(to_unsigned(character'pos(KAT_MSG(i)), 8));
            for j in 7 downto 0 loop
                kat_din <= byte_v(j);
                wait until falling_edge(clk);
            end loop;
        end loop;
        kat_en <= '0';
        wait until falling_edge(clk);
        if kat_crc = x"29B1" then
            report "TEST 1 PASS: CRC(""123456789"") = 0x29B1";
        else
            report "TEST 1 FAIL: CRC check value is wrong" severity error;
            errors := errors + 1;
        end if;

        ------------------------------------------------------------------
        -- Test 2: every packet with every fault mode
        ------------------------------------------------------------------
        for p in 0 to 3 loop
            for m in 0 to 3 loop
                sw <= std_logic_vector(to_unsigned(p, 2)) &
                      std_logic_vector(to_unsigned(m, 2));
                wait for 2 * CLK_PERIOD;

                -- press and release BTN1
                old_cnt := frame_count;
                btn(1) <= '1';
                wait for 10 * CLK_PERIOD;
                btn(1) <= '0';

                -- wait for the frame to finish, then a few clocks for the LEDs
                if frame_count = old_cnt then
                    wait until frame_count = old_cnt + 1 for 5 us;
                end if;
                wait for 5 * CLK_PERIOD;

                -- compare captured frame with the golden frame
                build_frame(p, gold, gold_len);
                flips := 0;
                for k in 0 to MAX_FRAME-1 loop
                    if k < gold_len and cap_bits(k) /= gold(k) then
                        flips := flips + 1;
                    end if;
                end loop;

                case m is
                    when 0      => exp_flip := 0; exp_led := "0011"; -- LD0 + LD1
                    when 1      => exp_flip := 1; exp_led := "1101"; -- LD0 + LD2 + LD3
                    when 2      => exp_flip := 2; exp_led := "1101";
                    when others => exp_flip := 8; exp_led := "1101";
                end case;

                if frame_count /= old_cnt + 1 then
                    report "TEST 2 FAIL: no frame seen for packet " & integer'image(p)
                        severity error;
                    errors := errors + 1;
                elsif cap_len /= gold_len or flips /= exp_flip or led /= exp_led then
                    report "TEST 2 FAIL: packet " & integer'image(p) &
                           " mode " & integer'image(m) &
                           " | bits " & integer'image(cap_len) & "/" & integer'image(gold_len) &
                           " | flipped " & integer'image(flips) &
                           " | LEDs wrong = " & boolean'image(led /= exp_led)
                        severity error;
                    errors := errors + 1;
                elsif m = 0 then
                    report "TEST 2 PASS: packet " & integer'image(p) &
                           " mode " & integer'image(m) &
                           " | " & integer'image(cap_len) & " bits, 0 flipped -> CRC OK";
                else
                    report "TEST 2 PASS: packet " & integer'image(p) &
                           " mode " & integer'image(m) &
                           " | " & integer'image(cap_len) & " bits, " &
                           integer'image(flips) & " flipped -> ERROR DETECTED";
                end if;

                wait for 10 * CLK_PERIOD;
            end loop;
        end loop;

        ------------------------------------------------------------------
        -- Test 3: reset clears the LEDs
        ------------------------------------------------------------------
        btn(0) <= '1';
        wait for 5 * CLK_PERIOD;
        btn(0) <= '0';
        wait for 3 * CLK_PERIOD;
        if led = "0000" then
            report "TEST 3 PASS: reset clears LEDs";
        else
            report "TEST 3 FAIL: LEDs not cleared by reset" severity error;
            errors := errors + 1;
        end if;

        ------------------------------------------------------------------
        if errors = 0 then
            report "===== ALL TESTS PASSED =====";
        else
            report "===== " & integer'image(errors) & " TEST(S) FAILED =====" severity error;
        end if;
        sim_done <= true;
        wait;
    end process;

end Behavioral;
