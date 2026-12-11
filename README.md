# CRC-16 Data Packet Error Detector (VHDL, Zybo Z7-10)

**Author:** Meetkumar Kapadiya  
**Course:** ECE 420, Digital System Design, CSUN, Fall 2026 (final project)

A transmitter sends data packets over a 1-bit serial link, one bit per clock, MSB first. A fault injector in the middle can corrupt bits on purpose, and the receiver checks every frame with a CRC-16. The result shows on the board LEDs.

| Item | Value |
|---|---|
| Vivado version | 2024.2 (also opened in 2025.2) |
| VHDL version | VHDL-2008 (every design and testbench file set to file type "VHDL 2008") |
| Target part | xc7z010clg400-1 (Digilent Zybo Z7-10) |
| Design top | `crc_packet_top` |
| Simulation top | `tb_crc_packet` |
| Clock | 125 MHz (`sysclk`, pin K17) |

## What it does
```
 PACKET_ROM --> packet_tx --(ser bit + valid)--> fault_injector --> packet_rx --> LEDs
                  |  CRC-16 (makes CRC)              (channel)       |  CRC-16 (checks)
```

Frame format: `| SOF 0x7E | LEN | PAYLOAD (LEN bytes) | CRC_H | CRC_L |`

CRC-16/CCITT-FALSE (poly 0x1021, init 0xFFFF, no final XOR) over LEN + PAYLOAD. The receiver runs the CRC over the data and the received CRC together, so a frame with no errors leaves a residue of 0x0000. That saves a 16-bit comparator and a buffer.

| Packet (SW3..2) | Payload | CRC | Frame bits |
|---|---|---|---|
| 00 | "HELLO" | 0x15CB | 72 |
| 01 | "CSUN" | 0x3294 | 64 |
| 10 | DE AD BE EF 01 02 03 04 | 0x9E85 | 96 |
| 11 | "ECE420" | 0x1858 | 80 |

| Fault mode (SW1..0) | Error injected |
|---|---|
| 00 | none |
| 01 | single bit (bit 20) |
| 10 | two bits (bits 20, 33) |
| 11 | 8-bit burst (bits 20–27) |

**Board I/O:** BTN0 = reset, BTN1 = send packet.  
LD0 = packet sent, LD1 = CRC PASS, LD2 = CRC FAIL, LD3 = fault injected.  
Pmod JE1/JE2 = serial data/valid after the channel (can be probed with a logic analyzer).

## Files
```
src/crc_pkg.vhd          constants, packet ROM, reference CRC function
src/crc16_serial.vhd     bit-serial CRC-16 LFSR (used by TX and RX)
src/packet_tx.vhd        packet framer + serializer (IDLE/SOF/DATA/CRC/FINISH FSM)
src/fault_injector.vhd   channel model with bit-flip fault injection
src/packet_rx.vhd        receiver / CRC checker
src/debounce.vhd         button debouncer + one-shot pulse
src/crc_packet_top.vhd   top level for Zybo Z7-10
sim/tb_crc_packet.vhd    self-checking testbench
constr/zybo_z7_10.xdc    pin + clock constraints
create_project.tcl       script that rebuilds the Vivado project
```

## Verification
The self-checking testbench runs 18 checks and ends with `===== ALL TESTS PASSED =====` at about 14 µs:
1. **Known-answer test:** CRC("123456789") = 0x29B1, the standard check value.
2. **All 4 packets × all 4 fault modes:** it captures each serial frame, compares it with a golden frame built from the reference CRC function (exactly 0, 1, 2 or 8 flipped bits), and checks the LEDs.
3. **Reset:** BTN0 clears all LEDs.

Every injected error (1-bit, 2-bit and 8-bit burst) is detected in every packet.

## How to run
**Option A (script):** In Vivado, go to **Tools → Run Tcl Script…** and pick `create_project.tcl`. Keep the project in a plain path such as `C:\ECE420\` (not OneDrive or the Desktop).

**Option B (manual):**
1. Create an RTL project with part `xc7z010clg400-1`.
2. Add design sources: everything in `src/` (tick **Copy sources into project**).
3. Add simulation source: `sim/tb_crc_packet.vhd`. Add constraints: `constr/zybo_z7_10.xdc`.
4. Set `crc_packet_top` as the design top and `tb_crc_packet` as the simulation top.
5. Set every file to VHDL-2008: `set_property file_type {VHDL 2008} [get_files *.vhd]`

**Simulate:** Run Behavioral Simulation, then type `run all` in the Tcl console.  
**Hardware:** Synthesis → Implementation → Generate Bitstream → Hardware Manager → Program Device.

## Limitations
- Detects errors but does not correct or resend them.
- Fault positions are fixed (bits 20, 33, 20–27), not random.
- Packets come from a small ROM rather than a live data source.
- Verified in simulation; not demonstrated on a physical board.
