This document defines the first draft of SPEC's `.nex` native executable
container. The format is not loaded or executed by SPEC 0.1.0 yet.

## Version 1 header

All integer fields are unsigned and little-endian. The header is 24 bytes,
followed immediately by the machine-code payload.

| Offset | Size | Field | Value or meaning |
| --- | ---: | --- | --- |
| 0 | 4 | Magic | ASCII `NEX` followed by a zero byte |
| 4 | 2 | Format version | `1` |
| 6 | 2 | Header size | `24` |
| 8 | 2 | Machine | `0x8664` (AMD64/x86-64) |
| 10 | 2 | Flags | `0` in version 1 |
| 12 | 4 | Image size | Payload size in bytes, excluding the header |
| 16 | 4 | Entry offset | Byte offset into the payload |
| 20 | 4 | Reserved | Must be zero |

The payload is position-independent x86-64 machine code. Version 1 has no
relocation table, imports, or dynamic linking. A valid entry offset must be
less than the image size. Loaders must reject truncated files, unsupported
versions or machines, nonzero reserved fields, and out-of-range entry offsets.

## Planned execution convention

When SPEC gains a native loader, it will call the entry point using the
System V AMD64 ABI:

```c
int nex_entry(const struct nex_api *api, const char *arguments);
```

`RDI` will contain the API-table pointer and `RSI` a NUL-terminated argument
string. The return value in `EAX` will be the process exit code. This calling
convention is a proposal for the first implementation and may change before a
loader is released.
