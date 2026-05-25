# gpu-status-sysfs

Read GPU memory and temperature straight from the DRM sysfs tree and flag the
cards that cross a threshold. No driver tools, no daemons, no network access.

## Quick start

```sh
git clone https://github.com/ecnomag/gpu-status-sysfs
cd gpu-status-sysfs
./bin/gpu-status --config ./config/gpu-status.json
```

Text rows, one per card:

```text
card0  mem 25%  temp 45C  ok
card1  mem 97%  temp 88C  warn
```

Machine readable output for a dashboard or a cron mail:

```sh
./bin/gpu-status --json
```

```json
{"tool":"gpu-status","version":"0.1.0","cards":[{"card":"card0","memory_percent":25,"memory_used_bytes":1000000,"memory_total_bytes":4000000,"temperature_c":45,"status":"ok"}]}
```

Exit status is 0 when every card is under its thresholds. With `--strict` a
breach returns 1, a usage problem returns 2, and an unreadable or empty sysfs
root returns 3.

## How it works

For each `cardN` under the configured root the script reads:

- `device/mem_info_vram_used` and `device/mem_info_vram_total` for memory
- `device/hwmon/hwmon*/temp1_input` for the temperature in millidegrees

Percentages use integer division of used over total. Temperatures are divided
by `temperature_divisor` before comparison. A card without an hwmon entry
prints `n/a` for temperature and is judged on memory alone.

## Options

| flag | meaning |
| --- | --- |
| `--config PATH` | read settings from PATH instead of the XDG default |
| `--json` | emit a single JSON document instead of text rows |
| `--strict` | exit 1 when any card is over a threshold |
| `-h`, `--help` | print usage |

Settings live in a flat JSON file; see `docs/CONFIG.md` for every key and its
default.

## Project layout

```text
bin/gpu-status        entry point and argument handling
lib/gpu.sh            sysfs readers, percentage and threshold helpers
config/gpu-status.json  example configuration
tests/run-tests.sh    fixture based checks against a fake sysfs tree
docs/CONFIG.md        configuration reference
```

## Development and tests

```sh
bash -n bin/gpu-status lib/gpu.sh tests/run-tests.sh
shellcheck -S error bin/gpu-status lib/gpu.sh tests/run-tests.sh
bash tests/run-tests.sh
```

The test harness builds a throwaway sysfs tree under `mktemp -d`, so it never
touches real hardware and needs no root access.

## Limitations

Only amdgpu style sysfs names are wired in by default. Other drivers work when
their memory file names are set in the config. Temperature is a single sensor
reading, not an average, and no history is kept between runs.

## License

MIT. See `LICENSE`.
