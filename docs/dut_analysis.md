# DUT Analysis: secworks `aes.v`

## Scope
- DUT: `third_party/aes/src/rtl/aes.v` (top) + `aes_core.v` and submodules
- Revision: secworks/aes @ `83cc270`, version register "0.60"
- Verification target: <AES-128 only, or AES-128 and AES-256?>

## Interface
| Port       | Dir | Width | Description                                                |
|------------|-----|-------|------------------------------------------------------------|
| clk        | in  | 1     | Clock, all logic on rising edge                            |
| reset_n    | in  | 1     | Reset, asynchronous, active low                            |
| cs         | in  | 1     | There is a transaction on the bus directed to this module. |
| we         | in  | 1     | Write enable when cs = 1, 1 for writing 0 for reading      |
| address    | in  | 8     | Which register is written or read                          |
| write_data | in  | 32    | Data that is written to the selected register              |
| read_data  | out | 32    | Data that is read from the selected register               |

## Bus protocol
- **Write:** single-cycle transaction. The master drives `cs = 1`, `we = 1`, 
  `address` and `write_data` for one clock cycle; the register is updated 
  on the next rising edge of `clk`.  
- **Read:** single-cycle transaction. The master drives `cs = 1`, `we = 0` and
  `address` for one clock cycle; `read_data` is combinational and 
  valid during that same cycle, so the master must sample it on the next
  rising edge of `clk`. Reads have no side effects.  
- **Handshake:** none. The slave always accepts a transaction in a single
  cycle; there is no ready or acknowledge signal.
- **Errors:** the bus has no error signal. A read from an unmapped address
  returns `0x00000000` in `read_data`; a write to an unmapped address is
  silently ignored. The master is never notified of an invalid access.

## Register map
| Addr      | Name            | Access | Fields                                                                                                                                                                                                      | Reset value                 |
|-----------|-----------------|--------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------|
| 0x00      | NAME0           | RO     | -                                                                                                                                                                                                           | 0x61657320 ("aes ")         |
| 0x01      | NAME1           | RO     | -                                                                                                                                                                                                           | 0x20202020 ("    ")         |
| 0x02      | VERSION         | RO     | -                                                                                                                                                                                                           | 0x302e3630 ("0.60")         |
| 0x08      | CTRL            | mixed  | [0] INIT (W, self-clearing), [1] NEXT (W, self-clearing), [2] ENCDEC (RO, mirror of CONFIG[0]), [3] KEYLEN (RO, mirror of CONFIG[1]), [31:4] reserved                                                       | 0x00000000                  |
| 0x09      | STATUS          | RO     | [0] READY, [1] VALID, [31:2] reserved                                                                                                                                                                       | 0x00000000 (volatile)       |
| 0x0a      | CONFIG          | WO     | [0] ENCDEC, [1] KEYLEN, [31:2] reserved  (readable via CTRL[3:2])                                                                                                                                           | 0x00000000                  |
| 0x10-0x17 | KEY0-KEY7       | WO     | KEY0 = bits [255:224], KEY1 = bits [223:192], KEY2 = bits [191:160], KEY3 = bits [159:128], KEY4 = bits [127:96],KEY5 = bits [95:64], KEY6 = bits [63:32], KEY7 = bits [31:0] (AES-128 uses KEY0–KEY3 only) | 0x00000000 (reads always 0) |
| 0x20-0x23 | BLOCK0-BLOCK3   | WO     | BLOCK0 = bits [127:96], BLOCK1 = bits [95:64],BLOCK2 = bits [63:32], BLOCK3 = bits[31:0]                                                                                                                    | 0x00000000 (reads always 0) |
| 0x30-0x33 | RESULT0-RESULT3 | RO     | RESULT0 = bits [127:96], RESULT1 = bits [95:64], RESULT2 = bits [63:32], RESULT3 = bits [31:0]                                                                                                              | 0x00000000 (volatile)       |

## Operation

### Programming sequence (AES-128 encryption)
1. Write CONFIG (0x0a) = 0x1 → ENCDEC = 1 (encrypt), KEYLEN = 0 (AES-128).
   Must be written before INIT: KEYLEN is sampled during key expansion.
2. Write KEY0–KEY3 (0x10–0x13) with the 128-bit key (KEY0 = MSW).
3. Write CTRL (0x08) = 0x1 → INIT (key expansion).
4. Poll STATUS (0x09) until READY = 1.
5. Write BLOCK0–BLOCK3 (0x20–0x23) with the plaintext (BLOCK0 = MSW).
6. Write CTRL (0x08) = 0x2 → NEXT (process one block).
7. Poll STATUS (0x09) until VALID = 1.
8. Read RESULT0–RESULT3 (0x30–0x33) (RESULT0 = MSW).

Steps 5–8 can be repeated for further blocks with the same key (one INIT per key).

### Decryption
Same sequence with CONFIG.ENCDEC = 0. Both datapaths share the round keys
stored in `aes_key_mem`, so INIT is only required when the key changes.
<!-- TODO: confirm by test -->

### Latency
- NEXT (AES-128): ~50 cycles (10 rounds × (4 S-box cycles + 1 round cycle)).
- INIT: to be measured in simulation.

### Decryption
<Qué cambia respecto al cifrado>

### Latency
<Ciclos aproximados de INIT y de NEXT>

## Findings

### F1: RESULT is not latched
- **What the code does:** `result_reg <= core_result;` (`aes.v`, line 197) runs every
  cycle with no condition, so `result_reg` is just `core_result` delayed by one cycle.
  `core_result` comes from a mux controlled by `encdec`.
- **Scenario:** encrypt a block (CONFIG.ENCDEC = 1), wait for STATUS.VALID = 1, then
  write CONFIG.ENCDEC = 0 without starting any operation. RESULT0-3 now return the
  output of the decipher datapath, while STATUS.VALID stays 1.
- **Impact:** software reads a result that is not the one it requested, with no
  indication that it changed.
- **Status:** hypothesis from code review, to be reproduced by a directed test.

### F2: CONFIG fields are not readable at the CONFIG address
- **What the code does:** ENCDEC and KEYLEN are written to CONFIG (word 0x0a, bits 0-1),
  but the read `case` has no entry for ADDR_CONFIG; they are only returned by CTRL
  (word 0x08, bits 2-3).
- **Impact:** reading CONFIG always returns 0. A driver that writes CONFIG and reads it
  back to check the write concludes that the write failed.
- **Status:** **reproduced** by `aes_f2_test` (expected to fail until the RTL is fixed).
  Writing CONFIG = 0x1 and reading it back returns 0x00000000 with resp = OKAY;
  CTRL reads 0x00000004.

## Verification implications
- **F1:** directed test `aes_f1_test` (planned): encrypt, wait for VALID, change
  CONFIG.ENCDEC, read RESULT and compare with the ciphertext. An assertion
  "RESULT stable while VALID = 1" would also catch it.
- **F2:** directed test `aes_f2_test` (done). The RAL `uvm_reg_bit_bash_seq` is expected
  to detect it as well, without a dedicated test.