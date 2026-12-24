# I2C Protocol - RTL Design & UVM Verification

An I2C master and two I2C slaves in SystemVerilog, sharing one open-drain bus. The master and the slaves are each verified on their own with UVM, then verified together at subsystem level, where the same agents and scoreboards are reused without changes.

## Repository structure

```text
.
├── I2C_Common/      Shared package and the bus protocol assertions
├── I2C_Master/      Master: design and UVM testbench
├── I2C_Slave/       Register slave and FIFO slave: design and UVM testbench
└── I2C_Subsystem/   Master and both slaves on one bus: integration testbench
```

## Design overview

### Master

The master runs one command at a time and ends each one with a `done` pulse.

| `cmd` | Command | Action on the bus |
|---|---|---|
| `00` | START | START, or repeated START if the master already owns the bus |
| `01` | STOP | STOP, the bus is free again |
| `10` | WRITE | Sends `wdata`, MSB first, and returns the slave's ACK bit on `ack_in` |
| `11` | READ | Receives a byte on `rdata` and sends `ack_out` as the ACK bit |

- WRITE, READ and STOP before a START are dropped, and the bus does not move.
- One SCL period is four quarters of `Q` clock cycles. With a 100 MHz clock, `Q = 25` gives 1 MHz and `Q = 250` gives 100 kHz.
- The master waits whenever a slave holds SCL low (clock stretching).

### Slaves

Both slaves use the same protocol engine, which finds START and STOP, compares the 7-bit address, shifts the data and drives the ACK bits.

| Slave | Address | Write transfer | Read transfer |
|---|---|---|---|
| Register slave | `0x48` | The first byte is the register pointer, the next bytes go to the registers. The pointer moves on after each byte and wraps from 7 to 0 | Bytes come from the current pointer onwards. Register 7 is a read-only ID, `0xA5` |
| FIFO slave | `0x3C` | Each byte is pushed. A full FIFO (8 bytes) answers with NACK. SCL is held low for 100 cycles after each accepted byte | Each byte is popped. An empty FIFO answers its address with NACK, and reading past the last byte returns `0xFF` |

## Verification

| Level | Design under test | Who plays the other side | Scoreboard |
|---|---|---|---|
| `I2C_Master` | Master | The driver answers as a slave: ACK or NACK, read data, clock stretching | Compares each command with what happened on SCL and SDA |
| `I2C_Slave` | Register slave and FIFO slave | The driver is the bus master | Reference model: a register array with a pointer, and a queue |
| `I2C_Subsystem` | Master and both slaves | Nobody, the bus is all RTL | Both block scoreboards |

Each test runs constrained-random transfers first, then directed sequences for the corner cases.

### Verification plan

| Label | Design requirement | Stimulus | Functional coverage | Check |
|---|---|---|---|---|
| MASTER_1 | START on a free bus, repeated START on a bus the master owns | Random, 25% of the transfers end without a STOP | `cp_start_kind`, `cp_cmd` transitions | Scoreboard, B4 |
| MASTER_2 | STOP frees the bus and both lines | Random, directed | `cp_cmd` | Scoreboard, M3, B2, B5 |
| MASTER_3 | WRITE sends 8 bits MSB first and returns the ACK bit | Random bytes, `00` and `FF` more often, 15% NACK | `cp_wdata`, `cp_ack_in` | Scoreboard, M5, M7 |
| MASTER_4 | READ receives 8 bits and sends the chosen ACK bit | Random bytes, last byte NACKed | `cp_rdata`, `cp_ack_out` | Scoreboard, M5 |
| MASTER_5 | The master waits while SCL is held low | 20% of the random commands, directed up to 1000 cycles | `cx_cmd_stretch`, `c_stretch` | M6, M8, scoreboard |
| MASTER_6 | Commands without a START are dropped | Directed illegal order | `cp_dropped`, `c_dropped_cmd` | M2, scoreboard |
| MASTER_7 | Reset in a transfer releases the bus | Random, directed | `c_reset_in_transfer` | M3, scoreboard |
| SLAVE_1 | A slave answers only its own address | Bus scan over `0x08` to `0x77`, 10% random unused addresses | `cx_device_ack`, `cx_device_rw` | Scoreboard, S3 |
| SLAVE_2 | A repeated START begins a new address byte | 20% of the random transfers | `cx_restart_rw` | S1, scoreboard |
| SLAVE_3 | Reset in a transfer returns the slaves to their reset state | Directed | `c_reset_in_transfer` | Scoreboard reads the reset values back |
| REG_1 | The first byte loads the pointer, which then auto-increments and wraps | Random, directed burst of 9 bytes, every pointer value | `cp_reg_ptr`, `cp_ptr_wrap` | Scoreboard, R2, R3 |
| REG_2 | Register 7 always reads the ID | Random, directed write to register 7 | `cp_id_write` | Scoreboard, R1 |
| FIFO_1 | A full FIFO refuses the byte and keeps its data | Random up to 10 bytes, directed fill past full | `cx_fifo_level_rw`, `cp_fifo_full_nack` | Scoreboard, F1, F2, F4 |
| FIFO_2 | An empty FIFO refuses a read, reading past the end returns `0xFF` | Random, directed drain past empty | `cp_fifo_empty_nack`, `cp_read_past_empty` | Scoreboard, F3, F4 |
| FIFO_3 | SCL is held low for exactly 100 cycles after each accepted byte | Every FIFO write | `cp_stretched`, `c_stretch` | Scoreboard, S6, S7 |
| BUS_1 | The bus follows the I2C protocol and its minimum times | All tests, all levels | `c_start`, `c_repeated_start`, `c_stop`, `c_nack`, `c_stretched_low` | B1 to B8 |

### Assertions

| File | Placed on | Rules |
|---|---|---|
| `I2C_bus_SVA` | SCL and SDA, in all three tops | B1 to B8: SDA stable while SCL is high, idle level, tLOW, tHIGH, tHD;STA, tBUF, tSU;DAT, tHD;DAT, no unknown values |
| `I2C_Master_SVA` | Bound to the master | M1 to M8: `done` pulse, dropped commands, bus ownership, waiting for SCL, byte length |
| `I2C_Slave_SVA` | Bound to the protocol engine and both slaves | S1 to S9 for the engine, R1 to R3 for the registers, F1 to F4 for the FIFO |

## How to run

Each level runs from its own folder with QuestaSim. For the full system:

```tcl
cd I2C_Subsystem
do run.do
```

`run.do` copies the shared files named in `src_files.list` into the folder, compiles, opens the waveform and runs the test. It keeps one original of every file, so an edit belongs in the original and not in the copy.

Coverage report, after the run:

```tcl
quit -sim
vcover report I2C_Subsystem.ucdb -details -annotate -all -output I2C_Subsystem_coverage.txt
```

For one block, do the same in `I2C_Master/` or `I2C_Slave/`.

## Contact
Rawan Abdelkader · E-mail: rawan.abdelkader2722@gmail.com
