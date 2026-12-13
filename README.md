# SPEC

SPEC is a small x86-64, terminal-first operating-system project. Version
0.1.0 is a UEFI-bootable shell prototype written in NASM. It runs under UEFI
firmware and is intended to be developed and tested in QEMU.

## Build and run

On Arch Linux or Garuda Linux, install the toolchain with:

```sh
sudo pacman -S --needed nasm lld qemu-desktop edk2-ovmf
```

Build the EFI application and launch it in QEMU:

```sh
make
make run
```

If OVMF is installed elsewhere, override its code image:

```sh
make run OVMF_CODE=/path/to/OVMF_CODE.fd
```

Command names are case-insensitive. Version 0.1.0 supports:

- `help` — list commands
- `ver` — show the SPEC version
- `cls` / `clear` — clear the terminal
- `cd PATH` — change the current directory on the boot volume
- `ls [PATH]` — list a directory
- `lsblk` — show the boot device's size, block size, and media flags
- `mkdir PATH` — create a directory on the boot volume
- `nn FILE` — open a small append-only text editor with a visible cursor marker
- `echo TEXT` — print text
- `nex` — report `.nex` support status
- `reboot` — restart the virtual machine
- `exit` — return to the UEFI firmware

The editor accepts printable ASCII, Enter, and Backspace. It shows the current
line and column; typing appends at the visible `|` marker. Ctrl+O/Ctrl+S saves
and Ctrl+X exits when there are no unsaved changes. Save failures report the
EFI status and requested-versus-written byte counts when available.

## Scope of 0.1.0

This release is a UEFI application, not yet a standalone kernel: UEFI provides
the screen, keyboard, and boot environment. It does not execute `.nex` files.
The initial `.nex` container proposal is in [docs/NEX_FORMAT.md](docs/NEX_FORMAT.md);
the file loader and executable ABI are future work.
