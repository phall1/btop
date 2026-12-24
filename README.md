# btop

A resource monitor for Linux and macOS, written in [Blood](https://github.com/anomalyco/blood). It shows CPU, memory, disks, network and processes in the terminal, and reads the same config keys as [btop](https://github.com/aristocratos/btop).

This is an independent rewrite. It does not contain the C++ sources of aristocratos/btop. See `NOTICE`.

## Platforms

| | Linux | macOS |
|---|---|---|
| CPU, per-core, load, uptime | `/proc` | `kern.cp_times`, `vm.loadavg`, `kern.boottime` |
| Memory and swap | `/proc/meminfo` | `hw.memsize`, `vm.page_*`, `vm.swapusage` |
| Disks | mounts + `statvfs` + `/proc/diskstats` | `getfsstat` (capacity; IO counters are not exposed here) |
| Network | `/proc/net/dev` | `sysctl` `NET_RT_IFLIST2` |
| Processes, signals | `/proc` + `kill` | `proc_listallpids`, `proc_pidinfo`, `kill` |
| Battery | `/sys/class/power_supply` | `pmset -g batt` |
| Temperature, frequency, GPU busy | sysfs when the kernel publishes them | frequency via `hw.cpufrequency` when the kernel publishes it |

Windows is not a target.

## Install

```sh
curl -fsSL https://github.com/phall1/btop/releases/latest/download/install.sh | sh
```

No variables. It installs into the first directory on `PATH` it can write, otherwise `~/.local/bin`. Linux x86_64 uses the release binary. A Mac with no binary yet builds that tag with Blood after `blood pkg fetch`.

## Build

Blood 0.0.22 or newer:

```sh
blood test
blood build -o btop
./btop
```

Config and themes live in `$XDG_CONFIG_HOME/btop` or `~/.config/btop`. A missing config is created when you change an option. Theme files use btop's `theme[name]="#rrggbb"` lines and belong in the `themes` directory.

## Keys

| Key | Action |
|---|---|
| `q`, Ctrl-C | quit |
| `h`, `?` | help |
| `o` | options |
| `/` | filter processes |
| `k` | signal the selected process |
| Enter | process details |
| Up/Down, or `j`/`k` with `vim_keys` | select |
| Left/Right | cycle sort |
| `t` | tree |
| `r` | reverse sort |
| `p` | pause the process list |
| `n` | next network interface |
| `+` / `-` | update interval |
| Esc | close the overlay |

Mouse wheel scrolls the process list. A click selects a row.

## Version

1.0.0. The compatibility contract is the command-line flags in `btop --help` and the config keys this program writes. Adding a key or a platform is a minor release. Removing or renaming one is a major release.
