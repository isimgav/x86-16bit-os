# x86 16-bit Operating System

A small 16-bit operating system for x86 real mode, written from scratch in NASM
assembly. It boots from a 1.44 MB floppy image, loads its own kernel off disk,
and drops you into an interactive shell. Built for CPTR 380 (Operating Systems)
at Walla Walla University by Jeffrey Piner and Gavin Isimbi.

## What it does

The bootloader sets up the stack, saves the boot drive, and loads the kernel
from the floppy using BIOS interrupts. The kernel then runs a command shell that
reads a line of input, parses it, and dispatches to one of its built-in commands:

| Command | Description | Example |
|---------|-------------|---------|
| `help` | List the available commands | `help` |
| `add` | Add two numbers | `add 89 24` |
| `sub` | Subtract two numbers | `sub 109 56` |
| `mul` | Multiply two numbers | `mul 87 22` |
| `exp` | Raise a number to a power | `exp 7 3` |
| `maloc` | Allocate a named block of memory | `maloc mymem 100` |
| `daloc` | Free a named block | `daloc mymem` |
| `sdmtbl` | Show the allocation table (name, size, base address) | `sdmtbl` |
| `echo` | Print text back to the terminal | `echo "hello world"` |
| `clear` | Clear the screen | `clear` |
| `exit` | Shut down | `exit` |

## How it's built

- **Bootloader (`bootloader.asm`)** — runs at `0x7C00`, initializes segment
  registers and the stack, and loads the kernel from the floppy via BIOS disk
  services before jumping into it.
- **Kernel (`kernel.asm`)** — the shell, an input parser, the arithmetic
  commands, and a **heap allocator**. The allocator tracks blocks in a linked
  list and supports **splitting** a free block when an allocation is smaller than
  the block, and **coalescing** adjacent free blocks back together on free, so
  memory doesn't fragment as you allocate and release named regions.
- Everything is keyboard- and BIOS-interrupt-driven; there is no operating
  system underneath — this *is* the operating system.

## Building and running

You need `nasm` to assemble and [DOSBox-X](https://dosbox-x.com/) to run the
image.

```sh
./build.sh     # assembles bootloader + kernel, concatenates, pads to 1.44 MB
./run.sh       # boots os.img in DOSBox-X
```

`build.sh` assembles both stages with `nasm -f bin`, concatenates them into
`os.img`, and zero-pads the result to exactly a 1.44 MB floppy (1,474,560
bytes) so it boots as a standard floppy image.

## Notes

This was a two-person course project for CPTR 380, co-developed by Jeffrey Piner
and Gavin Isimbi. The build and run scripts are set up for macOS (DOSBox-X under
`/Applications`); adjust the paths in `run.sh` for other systems.
