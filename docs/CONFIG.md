# gpu-status settings

The script reads one flat JSON object. Every key is optional and missing keys
fall back to the defaults below.

| key | default | meaning |
| --- | --- | --- |
| sysfs_root | /sys/class/drm | directory holding the cardN entries |
| memory_used_file | mem_info_vram_used | file under device/ with used bytes |
| memory_total_file | mem_info_vram_total | file under device/ with total bytes |
| memory_warn_percent | 90 | used over total ratio that marks a card |
| temperature_warn_c | 85 | temperature that marks a card |
| temperature_divisor | 1000 | raw units per degree Celsius |

## Example

```json
{
  "sysfs_root": "/sys/class/drm",
  "memory_warn_percent": 85,
  "temperature_warn_c": 80
}
```

## Choosing the file

```sh
GPU_STATUS_CONFIG=/etc/gpu-status.json ./bin/gpu-status
./bin/gpu-status --config ./config/gpu-status.json
```

## Parsing notes

Only string and bare number values are supported, one key per line, no nested
objects. That keeps the reader to grep and parameter expansion, so the tool
still runs from a rescue shell without python or jq.
