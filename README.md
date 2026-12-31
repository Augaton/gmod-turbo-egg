# Garry's Mod Turbo

[Français](README.fr.md)

[Pelican](https://pelican.dev) egg for an optimized Garry's Mod server.

| Engine | Contents |
|---|---|
| `rusty` (default) | [Rusty SRCDS](https://github.com/Augaton/rusty-srcds) |
| `original` | Valve's 64-bit srcds, [glua-turbo](https://github.com/Augaton/glua-turbo) and [gmsv_async_stdout](https://github.com/Augaton/gmsv_async_stdout) |

Turn on [MySQLOO](https://github.com/FredyH/MySQLOO) 9.7.6 with the `MYSQLOO` variable.

## Requirements

- An x86-64 CPU and about 10 GB of disk.
- 64-bit binary modules (`gmsv_*_linux64.dll`). 32-bit modules do not load: the console lists them at startup.

## Installation

In Pelican: Admin, Eggs, Import, then this link:

```
https://raw.githubusercontent.com/Augaton/gmod-turbo-egg/main/egg-gmod-turbo.yaml
```

## Panel settings

The server name, password, RCON password, loading screen and FastDL are set in the variables. An empty field keeps the value from `server.cfg`.

At startup, these settings are written to `cfg/panel.cfg`, and `exec panel.cfg` is added at the end of `server.cfg` if the line is missing. With no setting in the panel, `server.cfg` is not touched.

| Variable | Values |
|---|---|
| `GLUA_TURBO` | `auto`: on with `original`, off with `rusty`. `1`: always on. `0`: always off |
| `RUSTY_VERSION` | `latest`, or a number such as `1.3.2` to stay on that version |
| `EXTRA_ARGS` | Arguments added at the end of the command, for example `-allowlocalhttp +sv_hibernate_think 1` |
| `SCRIPT_UPDATE` | `1`: the start script updates itself. `0`: it only changes on reinstall |

A server installed before version 1.0.0 must be reinstalled once. Its `GLUA_TURBO` stays at `1` or `0`: choose `auto`.

## Updates

| What | When |
|---|---|
| Garry's Mod | At every start |
| glua-turbo | At every start if it is on, to its latest [release](https://github.com/Augaton/glua-turbo/releases) |
| Rusty SRCDS | By itself (configurable in `rusty.ini`), unless `RUSTY_VERSION` pins a version |
| Start script | At every start, to the latest [release](https://github.com/Augaton/gmod-turbo-egg/releases) of this repository. If it fails before launching the engine, the previous version comes back |
| gmsv_async_stdout and MySQLOO | When the server is reinstalled |
| The egg | Update button in Pelican |

A reinstall keeps these files: `server.cfg`, `autoexec.cfg`, `mount.cfg`, `network.cfg`, `game.cfg`, `listenserver.cfg`, `mapcycle.txt` and `settings/users.txt`. Other original Garry's Mod files are reset.

## Troubleshooting

| Message | Solution |
|---|---|
| `SHA-256 not found` | GitHub is limiting downloads: try again in an hour |
| `SteamCMD could not install Garry's Mod` | Free some disk space, then reinstall |
| `not found: reinstall the server` | Reinstall the server from the panel |
| `these modules in garrysmod/lua/bin do not work here` | Install their `_linux64.dll` version |
| `could not be installed, keeping the current version` | Check that the version exists in the [releases](https://github.com/Augaton/rusty-srcds/releases), then restart |
| `extra arguments ignored` | Close the quote in `EXTRA_ARGS` |
| `start script … failed, back to …` | Nothing to do: the previous version is running and the failed one is skipped |
| The server stays "starting" | It is waiting for Steam: check its connection and the GSLT token |

## Benchmarks

Median of 3 runs, December 27, 2026. 2.1 GHz Xeon virtual machine, 2 cores for the server, `gm_construct`, sandbox, 66 ticks per second. The 64 players are simulated by Rusty SRCDS's `botclient`.

CPU used (100% = one core):

| | Original | Original + glua-turbo | Rusty 1.3.2 | Rusty 1.3.2 + glua-turbo |
|---|---:|---:|---:|---:|
| 64 players | 113% | 111% | 56% | 60% |
| 64 players and 80 addon hooks | 110% | 112% | 70% | 80% |
| 64 players and 300 moving props | 106% | 105% | 104% | 99% |
| 24 bots (`bot`), no players | 22% | 22% | 17% | 16% |

Time between two ticks, 99th percentile (15 ms is ideal):

| | Original | Original + glua-turbo | Rusty 1.3.2 | Rusty 1.3.2 + glua-turbo |
|---|---:|---:|---:|---:|
| 64 players | 51 ms | 57 ms | 20 ms | 21 ms |
| 64 players and 80 addon hooks | 59 ms | 40 ms | 21 ms | 19 ms |
| 64 players and 300 moving props | 170 ms | 220 ms | 27 ms | 23 ms |

Time of one Lua call, in nanoseconds:

| | Original | Original + glua-turbo | Rusty 1.3.2 | Rusty 1.3.2 + glua-turbo |
|---|---:|---:|---:|---:|
| `hook.Run`, 4 hooks | 183 | 30 | 10 | 11 |
| `hook.Run`, 40 hooks | 1370 | 127 | 100 | 107 |
| Entity field (`ent.field`) | 65 | 0.3 | 0.3 | 0.3 |
| `Player:SteamID64` | 133 | 0.3 | 0.3 | 0.3 |

Memory at the end: 291 MB, 292 MB, 332 MB and 344 MB.

- Rusty SRCDS brings almost all of the CPU gain with players. It uses more memory in this test.
- glua-turbo makes Lua calls much faster on the original engine, but its effect on total CPU stays within measurement noise here. It matters most for addons heavy in Lua.
- On Rusty 1.3.2, glua-turbo brings no clear gain in these tests.
- Rusty 1.3.2 was built from source, at the commit of tag `v1.3.2`.

### Rusty SRCDS 1.3.13

CPU used (100% = one core):

| | Rusty 1.3.2 | Rusty 1.3.13 | Rusty 1.3.13 + glua-turbo |
|---|---:|---:|---:|
| 64 players | 52% | 48% | 53% |
| 64 players and 80 addon hooks | 70% | 62% | 73% |
| 64 players and 300 moving props | 106% | 105% | 98% |
| Empty server, 33 ticks per second, `gm_flatgrass` | 0.64% | 0.16% | – |

Published Rusty binaries, measured in turn on December 31, 2026 (3 runs, 2 runs for the empty server). Do not compare with the tables above: the machine was not the same. Differences of a few points between runs are normal. An empty server sleeps since 1.3.3; with `+sv_hibernate_think 1`, it uses 0.6%.

## Publishing a version

1. Edit the files in `src/` and raise `EGG_VERSION` in `src/main.sh`.
2. Run `python3 build.py`, then push to `main`.
3. Create a release whose tag is `v` followed by that version, such as `v1.0.1`.

`src/start.sh` and `src/install.sh` only reach a server when it is reinstalled.

## Rusty SRCDS license

A hosting company cannot offer Rusty SRCDS to its customers without written permission from Oracle, the author of Lemni SRCDS. See [its license](https://github.com/Augaton/rusty-srcds/blob/main/LICENSE.md).
