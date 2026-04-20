# Verilog Projects

This repo now contains a first "industry-style cleanup" pass across the original three projects:

1. `I2C and SPI Protocols`
2. `Floating Point IEEE 754 Addition Subtraction`
3. `Pipelined Multiplier`

The goal of this pass was to move the projects away from demo-only RTL and toward cleaner synthesizable structure, clearer interfaces, and self-checking verification.

## 1) I2C and SPI Protocols

### SPI

Files:

- `I2C and SPI Protocols/SPI/Master.v`
- `I2C and SPI Protocols/SPI/Slave.v`
- `I2C and SPI Protocols/SPI/Loopback.v`
- `I2C and SPI Protocols/SPI/Master_tb.v`

What is improved:

- Added a self-checking loopback testbench instead of a monitor-only bench.
- The SPI verification now checks both directions of the full-duplex transfer.
- The project is still parameterized by `CPOL`, `CPHA`, word width, and clock ratio.

Current scope:

- Single-transfer SPI controller/slave demo
- Loopback-oriented verification
- No FIFO/register-bus wrapper yet

### I2C

Files:

- `I2C and SPI Protocols/I2C/Master.v`
- `I2C and SPI Protocols/I2C/Slave.v`
- `I2C and SPI Protocols/I2C/tbmast.v`

What is improved:

- Replaced the old `#delay`-driven master with a clocked FSM-based controller.
- Switched `sda` to open-drain behavior with `inout` wiring.
- Added a small register-memory slave model that supports register-addressed write/read traffic.
- Added a self-checking bus-level testbench.

Current scope:

- Single-byte register write
- Single-byte register read using repeated-start
- ACK/NACK handling and error flagging

Not implemented yet:

- Clock stretching
- Arbitration lost / multi-master support
- Multi-byte burst transactions

### Timing diagrams

![SPI timing diagram](I2C%20and%20SPI%20Protocols/SPI/SPI.png)

![I2C timing diagram](I2C%20and%20SPI%20Protocols/I2C/I2C.png)

## 2) Floating Point IEEE 754 Addition/Subtraction

Files:

- `Floating Point IEEE 754 Addition Subtraction/Addition_Subtraction.v`
- `Floating Point IEEE 754 Addition Subtraction/Addition_Subtraction_tb.v`

What is improved:

- Replaced the old adder/subtractor with a cleaner FP32-oriented implementation.
- Added handling for zero, infinity, and NaN classes.
- Added rounding support using guard/round/sticky bits.
- Added `invalid`, `overflow`, `underflow`, and `inexact` outputs in the core module `fp32_add_sub`.
- Kept the legacy `Addition_Subtraction` wrapper for compatibility.

Current scope:

- Single-precision add/subtract datapath
- More realistic normalization and rounding flow
- Self-checking directed testbench

Note:

- This is a major upgrade from the original demo, but it is still not a fully certified IEEE-754 IP block with exhaustive compliance testing or NaN payload propagation rules.

![Floating point processing timeline](Floating%20Point%20IEEE%20754%20Addition%20Subtraction/Addition-substraction.png)

## 3) Pipelined Multiplier

Files:

- `Pipelined Multiplier/pipelined_multiplier.v`
- `Pipelined Multiplier/pipelined_multiplier_tb.v`

What is improved:

- Replaced the old multiplier body with an FP32 multiplication core plus a cleaner 3-stage-style pipeline wrapper.
- Added `in_valid` / `out_valid` behavior in `fp32_pipelined_multiplier`.
- Added `invalid`, `overflow`, `underflow`, and `inexact` flags.
- Kept the legacy `MULTI_32bit` wrapper for compatibility with the original top-level naming.

Current scope:

- Single-precision multiply datapath
- Pipeline-friendly wrapper
- Self-checking directed testbench

Note:

- Like the adder, this is a stronger engineering version of the original project, but not yet a full production signoff-quality FP IP with exhaustive compliance regression.

![Pipeline timing diagram](Pipelined%20Multiplier/pipeline.png)

## Verification

HDL benches added in this repo:

- `Floating Point IEEE 754 Addition Subtraction/Addition_Subtraction_tb.v`
- `Pipelined Multiplier/pipelined_multiplier_tb.v`
- `I2C and SPI Protocols/I2C/tbmast.v`
- `I2C and SPI Protocols/SPI/Master_tb.v`

Python vector check added:

- `scripts/verify_fp_vectors.py`

Verified locally in this workspace:

- `python scripts/verify_fp_vectors.py`

Result:

- `verify_fp_vectors: PASS`

Important note:

- No HDL simulator was installed in the current environment, so the Verilog/SystemVerilog testbenches were prepared but not executed in this workspace.

## How To Run The Benches

If `iverilog` is available on your machine, these are the intended commands:

### Floating-point add/sub

```powershell
iverilog -o add_tb "Floating Point IEEE 754 Addition Subtraction/Addition_Subtraction.v" "Floating Point IEEE 754 Addition Subtraction/Addition_Subtraction_tb.v"
vvp .\add_tb
```

### Floating-point multiplier

```powershell
iverilog -o mul_tb "Pipelined Multiplier/pipelined_multiplier.v" "Pipelined Multiplier/pipelined_multiplier_tb.v"
vvp .\mul_tb
```

### I2C

```powershell
iverilog -o i2c_tb "I2C and SPI Protocols/I2C/Master.v" "I2C and SPI Protocols/I2C/Slave.v" "I2C and SPI Protocols/I2C/tbmast.v"
vvp .\i2c_tb
```

### SPI

```powershell
iverilog -o spi_tb "I2C and SPI Protocols/SPI/Master.v" "I2C and SPI Protocols/SPI/Slave.v" "I2C and SPI Protocols/SPI/Loopback.v" "I2C and SPI Protocols/SPI/Master_tb.v"
vvp .\spi_tb
```
