# Changelog

## 1.1.0 - 2026-12-24

Release binaries for Linux x86_64, Linux arm64, and macOS arm64. The installer selects one from `uname`.

## 1.0.0 - 2026-12-24

First release of the Blood rewrite.

- Linux and macOS resource monitor: CPU, memory, swap, disks, network, processes.
- Process sort, filter, tree, pause, detail and signals.
- btop-compatible config keys for the options this version implements. Unknown lines are preserved.
- Builtin Default and TTY themes, plus `theme[name]="#rrggbb"` files.
- Help and options overlays, mouse selection, presets.

Not in this version: NVML, ROCm, IOKit GPU and SMC temperature, disk IO rates on macOS, FreeBSD, NetBSD, OpenBSD and Windows.
