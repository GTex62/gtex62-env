# gtex62-env

`gtex62-env` is a Conky suite built on the shared [`gtex62-core`](../gtex62-core/README.md) engine, following the same
suite/engine split as [`gtex62-osa`](../gtex62-osa/README.md), [`gtex62-sitrep`](../gtex62-sitrep/README.md) and
[`gtex62-doctor`](../gtex62-doctor/README.md).

ENV is an indoor air console for an AirGradient sensor. Open it when something on the OSA ENV panel is worth a closer
look: it shows the last 24 hours of the room beside the outdoor air, when the windows, humidifier, heater and HVAC were
on, and a short log of what changed. The suite only draws; the engine gathers the data and decides what matters.

## Table of Contents

- [Screenshot](#screenshot)
- [Requirements](#requirements)
- [Quick Start](#quick-start)
- [Setup](#setup)
- [Reading the Widget](#reading-the-widget)
- [Customization](#customization)
- [Troubleshooting](#troubleshooting)
- [Repository Layout](#repository-layout)
- [License](#license)

## Screenshot

![gtex62-env, lcd_midnightbluegray palette](screenshots/env-main-lcd_midnightbluegray.jpg)

*`lcd_midnightbluegray` palette.*

## Requirements

- An [AirGradient](https://www.airgradient.com/) indoor monitor reachable on your network
- Conky with Lua and Cairo support, for example `conky-all`
- `bash`, `curl`, `jq`, `python3` (3.11 or newer)
- `gtex62-core` 0.22.0 or newer (0.22.1 for Celsius)
- The font `GTex62 OSA` from `gtex62-shared-assets` (core's `scripts/install-fonts.sh` installs it). Titles use
  `Eurostile LT Std`, a commercial font that is not included; without it another font is substituted
- An OpenWeather API key for the outdoor lines and the advisor; an AirNow key is optional
- `feh`, only if you want the launcher to apply shared wallpapers
- Optional: Home Assistant recording the same sensor, for the hours this machine was off and for the device strips

```text
~/.config/conky/
├── gtex62-core/
├── gtex62-env/
└── gtex62-shared-assets/
```

## Quick Start

```bash
~/.config/conky/gtex62-env/scripts/start-conky.sh
```

The first run writes `~/.config/gtex62-core/suites/env.toml`, then asks for a palette and a wallpaper.

## Setup

1. In `~/.config/gtex62-core/site.toml`, set your location, aviation station and API keys.
2. Turn on the AirGradient provider: `airgradient = true` under `[providers]` in `~/.config/gtex62-core/core.toml`, and
   set the sensor's address in `profiles/airgradient/indoor.toml`.
3. In the same profile, turn on the 24-hour history the widget draws:

   ```toml
   [history]
   enabled = true
   ```

4. The example profile ships with `shadow = true` under `[advisor]`: verdicts are logged but not shown, and the
   `ADVISOR` line reads `SHADOW MODE`. Set it to `false` to see them.
5. Optional, Home Assistant. Set `[ha_export]` (sensor prefix, thermostat, weather entity, plugs, window helper) and
   install the export timer. To keep the data a few minutes old instead of a day, add the 30-hour extract:
   `gtex62-core/scripts/airgradient-ha-export.py --print-ha-setup` prints what to add to Home Assistant. All of it is
   described in `gtex62-core/examples/runtime/profiles/airgradient/indoor.toml.example`.

Restart ENV after changing these.

Without Home Assistant the sparklines cover the hours the suite was running, and the strips read `--`.

## Reading the Widget

| Part | Content |
| --- | --- |
| `DATA` | `NOMINAL`, or the advisor's alert, a spike notice, or what is wrong with a data source |
| `SRC` | The sensor's label and the time of the newest Home Assistant row |
| `ADVISOR` | The ventilation advisor's current reason and since when |
| ATMOS | 24 hours of CO2, VOC, NOx, PM2.5, temperature and dew point. The newest reading is at the right edge |
| VALUE | Current reading, `indoor/outdoor` where both exist, over the 24-hour indoor low-high |
| Strips | Windows, humidifier, heater, HVAC: filled while on (HVAC: heating or cooling, not the fan alone) |
| WATCH LOG | The most notable changes in the readings, oldest first. Window and plug switching shows on the strips |
| REMARKS | Dry spells, forecasts, weather notices, a rare high of the last 7 days, wind, thermostat circulation mode |

- Solid line indoor, dashed outdoor, dotted the level at which the advisor asks for fresh air.
- A reversed number is one the advisor is acting on.
- A short vertical mark on a line is a Watch Log event.
- Hatching means no data. A break in a line is a hole in the record; nothing is bridged.

## Customization

Everything is in `theme/`:

- `theme.lua`: monitor (`theme.monitor_head`), vertical scales (`theme.atmos.rows`), Watch Log row count, which events
  it leaves out (`theme.watch.skip`) and all of its words, remark wording
- `layout.lua`: `layout.scale`
- `palettes.lua`: the same catalog as the other suites

TEMP and DEW are shown in Celsius when the weather profile asks for it (`units = "metric"` under `[request]` in
`profiles/weather/home.toml`), in Fahrenheit otherwise. The vertical scales stay defined in Fahrenheit.

The advisor's thresholds, the plug on-levels and the Watch Log's smallest changes belong to the engine, in the
airgradient profile. The full rules are in
[`gtex62-core/docs/env-widget-design.md`](../gtex62-core/docs/env-widget-design.md).

## Troubleshooting

| Seen | Meaning |
| --- | --- |
| `NO HISTORY`, empty plots | `[history] enabled = true` is missing from the airgradient profile |
| `AG STALE` | The sensor has not answered for three minutes |
| `PARTIAL - AIR CACHE MISSING` | The air provider has not written yet |
| Strips read `--` | No Home Assistant data in the last 20 minutes |
| Anything else | Launch `gtex62-doctor` |

## Repository Layout

```text
gtex62-env/
├── lua/
│   ├── lib/        JSON decoder
│   ├── suite/      env.lua (files to view model), runtime.lua (theme reload)
│   ├── ui/         frame.lua (drawing)
│   └── widgets/    Conky entry point
├── scripts/        start-conky.sh, bootstrap-runtime-root.sh
├── theme/          theme, layout, panels, palettes
├── widgets/        env-main.conky.conf
└── suite.toml
```

## License

MIT. See [LICENSE](LICENSE).
