#!/usr/bin/env bash
set -euo pipefail

# Assemble bootloader and kernel
nasm -f bin bootloader.asm -o bootloader.bin
nasm -f bin kernel.asm -o kernel.bin

# Concatenate into os.img
cat bootloader.bin kernel.bin > os.img

# Target size: 1.44MB floppy (1474560 bytes)
TARGET=1474560
SIZE=$(stat -f%z os.img)   # macOS stat

if (( SIZE > TARGET )); then
  echo "ERROR: os.img is ${SIZE} bytes, larger than ${TARGET}"
  exit 1
fi

PAD=$(( TARGET - SIZE ))

# Pad with zeros to exactly 1.44MB
if (( PAD > 0 )); then
  # Append PAD zero bytes
  dd if=/dev/zero bs=1 count="$PAD" >> os.img 2>/dev/null
fi

# Verify final size
FINAL=$(stat -f%z os.img)
if (( FINAL == TARGET )); then
  echo "Image is exactly 1.44MB"
else
  echo "Image size is ${FINAL} bytes — should be ${TARGET}"
  exit 1
fi