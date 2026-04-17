# Verilog Projects

This folder contains the three Verilog projects I picked as the strongest from the mini-project set:

1. **I2C and SPI Protocols**
2. **Floating Point IEEE 754 Addition/Subtraction**
3. **Pipelined Multiplier**

## 1) I2C and SPI Protocols

This project is split into two serial-bus demos:

- **SPI**: `SPI\Master.v`, `SPI\Slave.v`, `SPI\Loopback.v`
- **I2C**: `I2C\Master.v`, `I2C\Slave.v`

### What it does

- SPI master generates `sclk`, `cs_n`, `mosi`, and `finish`.
- SPI slave captures `mosi`, drives `miso`, and raises `data_valid`.
- SPI loopback connects master and slave so both directions can be checked.
- I2C master generates start-style transfers using `sda` and `scl`.
- I2C slave watches address, register, and data bits and stores/returns bytes.

### SPI timing diagram

```text
clk    : ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐
         └─┘ └─┘ └─┘ └─┘ └─┘
start  : ____/‾‾‾‾‾\____________
cs_n   : ‾‾‾‾\__________________/‾‾
sclk   : ____/‾\_/‾\_/‾\_/‾\_/‾\___
mosi   : ====b7==b6==b5==b4==b3==...
miso   : ====d7==d6==d5==d4==d3==...
finish : ________________________/‾
```

### I2C timing diagram

```text
SCL    : ‾‾‾‾\_/‾\_/‾\_/‾\_/‾\_/‾\_
SDA    : ‾\_START_ address+rw _ACK_ register _ACK_ data _ACK_ ‾
          ↓
          START: SDA falls while SCL is high
```

## 2) Floating Point IEEE 754 Addition/Subtraction

Main file: `Floating Point IEEE 754 Addition Subtraction\Addition_Subtraction.v`

### What it does

- Compares exponent fields.
- Aligns the smaller mantissa by shifting.
- Adds or subtracts based on sign and `add_sub_signal`.
- Normalizes the result with a priority encoder.
- Flags invalid exponent values as `exception`.

### Processing timeline

```text
a,b,op   : stable ──────────────┐
align    :        compare exp   ├── shift smaller mantissa
arith    :                        ├── add / subtract significands
norm     :                             ├── normalize result
res      :                                  stable output
```

## 3) Pipelined Multiplier

Main file: `Pipelined Multiplier\pipelined_multiplier.v`

### What it does

- Breaks multiplication into pipeline stages `P1`, `P2`, and `P3`.
- Latches sign, mantissa, and exponent parts across cycles.
- Produces the final 32-bit floating-point result after the pipeline fills.

### Pipeline timing diagram

```text
clk   :  ↑1   ↑2   ↑3   ↑4   ↑5
P1    :  in   reg  reg  reg  reg
P2    :       in   reg  reg  reg
P3    :            in   reg  reg
F     :                 valid out
```

## Folder layout

```text
verilog-projects
├─ I2C and SPI Protocols
├─ Floating Point IEEE 754 Addition Subtraction
└─ Pipelined Multiplier
```

