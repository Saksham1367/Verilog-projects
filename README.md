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

![SPI timing diagram](I2C%20and%20SPI%20Protocols/SPI/SPI.png)

### I2C timing diagram

![I2C timing diagram](I2C%20and%20SPI%20Protocols/I2C/I2C.png)

## 2) Floating Point IEEE 754 Addition/Subtraction

Main file: `Floating Point IEEE 754 Addition Subtraction\Addition_Subtraction.v`

### What it does

- Compares exponent fields.
- Aligns the smaller mantissa by shifting.
- Adds or subtracts based on sign and `add_sub_signal`.
- Normalizes the result with a priority encoder.
- Flags invalid exponent values as `exception`.

### Processing timeline

![Floating point processing timeline](Floating%20Point%20IEEE%20754%20Addition%20Subtraction/Addition-substraction.png)

## 3) Pipelined Multiplier

Main file: `Pipelined Multiplier\pipelined_multiplier.v`

### What it does

- Breaks multiplication into pipeline stages `P1`, `P2`, and `P3`.
- Latches sign, mantissa, and exponent parts across cycles.
- Produces the final 32-bit floating-point result after the pipeline fills.

### Pipeline timing diagram

![Pipeline timing diagram](Pipelined%20Multiplier/pipeline.png)

## Folder layout

```text
verilog-projects
├─ I2C and SPI Protocols
├─ Floating Point IEEE 754 Addition Subtraction
└─ Pipelined Multiplier
```

