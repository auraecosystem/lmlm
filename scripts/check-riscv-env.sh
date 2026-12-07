#!/usr/bin/env bash
set -e

echo "Checking RISC-V development environment..."

# 1. Check required environment variables
if [ -z "${RISCV}" ]; then
    echo "WARNING: \$RISCV environment variable is not set."
else
    echo "OK: \$RISCV is set to ${RISCV}"
fi

# 2. Check for RISC-V GCC toolchain
TOOLCHAIN=""
for prefix in riscv64-unknown-elf- riscv64-linux-gnu- riscv64-unknown-linux-gnu-; do
    if command -v "${prefix}gcc" >/dev/null 2>&1; then
        TOOLCHAIN="${prefix}"
        break
    fi
done

if [ -n "${TOOLCHAIN}" ]; then
    echo "OK: Found toolchain (${TOOLCHAIN}gcc)"
else
    echo "ERROR: No RISC-V GCC toolchain found in PATH."
    exit 1
fi

# 3. Check for QEMU emulator
if command -v qemu-system-riscv64 >/dev/null 2>&1; then
    echo "OK: Found qemu-system-riscv64"
else
    echo "WARNING: qemu-system-riscv64 not found in PATH."
fi

echo "Environment check complete!"
