# x86 16-bit Operating System

A small operating system written from scratch in x86 assembly. It boots from a
floppy disk image, loads its own kernel, and gives you a shell where you can type
commands.

Jeffrey Piner and I (Gavin Isimbi) built it for CPTR 380, Computer Architecture,
at Walla Walla University in Winter 2026.

## What it can do

| Command | What it does | Example |
|---------|--------------|---------|
| `help` | Lists the commands | `help` |
| `add` | Adds two numbers | `add 89 24` |
| `sub` | Subtracts two numbers | `sub 109 56` |
| `mul` | Multiplies two numbers | `mul 87 22` |
| `exp` | Raises a number to a power | `exp 7 3` |
| `echo` | Prints your text back | `echo "hello world"` |
| `clear` | Clears the screen | `clear` |
| `exit` | Shuts down | `exit` |

## How it works

1. **The bootloader starts first.** The BIOS loads it into memory at `0x7C00`. It
   sets up the stack, loads the kernel from the floppy, and jumps to it.
2. **The kernel runs the shell.** It uses BIOS interrupts to read the keyboard and
   print to the screen.
3. **The parser figures out what you typed.** It skips the leading spaces, separates
   the command from its attributes, and compares the command to the ones it knows,
   character by character.
4. **The math commands convert the text to numbers.** What you type is just ASCII
   characters, so each digit has to be turned into a real number before the
   processor can use it, then turned back into text to print the answer.

If you type something wrong, like a letter where a number should be, the shell tells
you and goes back to the prompt.

## Run it

You need [NASM](https://www.nasm.us/) and [DOSBox-X](https://dosbox-x.com/). The
scripts are written for macOS.

```sh
./build.sh     # makes os.img, a 1.44 MB floppy image
./run.sh       # boots it in DOSBox-X
```

If DOSBox-X is not in your Applications folder, tell the script where it is:

```sh
DOSBOX=/path/to/dosbox-x ./run.sh
```

## What doesn't work yet

- **Memory commands.** `maloc`, `daloc` and `sdmtbl` show up in `help`, but in this
  version they only print their own name. The memory allocator is not in this code.
- **Big or negative results.** Everything is 16-bit, so the largest number is 65535.
  Anything past that wraps around with no warning. For example, `sub 8 10` gives
  65534 instead of -2.

## What we'd do differently

We compare your command to every known command one at a time. It is redundant, but we
kept it because it was simple. We also ended up putting everything in `kernel.asm`
because we couldn't get jumps between separate files to work. That solved the
problem, but it made the functions harder to keep track of.

## Files

| File | What it is |
|------|------------|
| `bootloader.asm` | Loads the kernel from the floppy |
| `kernel.asm` | The shell, the parser and the commands |
| `build.sh`, `run.sh` | Build the image and boot it |
