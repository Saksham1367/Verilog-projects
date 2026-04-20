import struct
import sys

import numpy as np


def bits_to_f32(bits: int) -> np.float32:
    return np.float32(struct.unpack("<f", struct.pack("<I", bits & 0xFFFFFFFF))[0])


def f32_to_bits(value: np.float32) -> int:
    return struct.unpack("<I", struct.pack("<f", np.float32(value)))[0]


def check_numeric_case(name: str, op: str, a_bits: int, b_bits: int, expected_bits: int) -> int:
    a_val = bits_to_f32(a_bits)
    b_val = bits_to_f32(b_bits)
    if op == "add":
        got_bits = f32_to_bits(np.float32(a_val + b_val))
    elif op == "sub":
        got_bits = f32_to_bits(np.float32(a_val - b_val))
    elif op == "mul":
        got_bits = f32_to_bits(np.float32(a_val * b_val))
    else:
        raise ValueError(op)

    if got_bits != expected_bits:
        print(f"FAIL {name}: got=0x{got_bits:08X} exp=0x{expected_bits:08X}")
        return 1
    return 0


def main() -> int:
    failures = 0

    add_numeric = [
        ("1.0 + 1.0", "add", 0x3F800000, 0x3F800000, 0x40000000),
        ("3.5 - 1.25", "sub", 0x40600000, 0x3FA00000, 0x40100000),
        ("-2.5 + 1.25", "add", 0xC0200000, 0x3FA00000, 0xBFA00000),
        ("min subnormal + min subnormal", "add", 0x00000001, 0x00000001, 0x00000002),
    ]

    mul_numeric = [
        ("1.5 * 2.0", "mul", 0x3FC00000, 0x40000000, 0x40400000),
        ("-2.5 * 4.0", "mul", 0xC0200000, 0x40800000, 0xC1200000),
        ("min subnormal * 1.0", "mul", 0x00000001, 0x3F800000, 0x00000001),
    ]

    for name, op, a_bits, b_bits, expected_bits in add_numeric + mul_numeric:
        failures += check_numeric_case(name, op, a_bits, b_bits, expected_bits)

    # Explicit special-case expectations used by the benches.
    special_expectations = [
        ("max finite + max finite", 0x7F800000, 0x7F800000),
        ("max finite * 2.0", 0x7F800000, 0x7F800000),
    ]

    with np.errstate(over="ignore", invalid="ignore"):
        add_overflow = f32_to_bits(
            np.float32(np.float32(np.finfo(np.float32).max) + np.float32(np.finfo(np.float32).max))
        )
    if add_overflow != special_expectations[0][1]:
        print(f"FAIL {special_expectations[0][0]}: got=0x{add_overflow:08X}")
        failures += 1

    with np.errstate(over="ignore", invalid="ignore"):
        mul_overflow = f32_to_bits(np.float32(np.float32(np.finfo(np.float32).max) * np.float32(2.0)))
    if mul_overflow != special_expectations[1][1]:
        print(f"FAIL {special_expectations[1][0]}: got=0x{mul_overflow:08X}")
        failures += 1

    if failures:
        print(f"verify_fp_vectors: FAIL ({failures} mismatches)")
        return 1

    print("verify_fp_vectors: PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
