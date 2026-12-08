# SD-KranesStatusWarning tests

Game 0.8.0, Linux Proton.

| Case | Result |
|---|---|
| `lua selftest.lua`: threshold levels at and around 50/25 (Health, Radiation) and 30/15 (Hunger, Thirst), nil reading, partial config, shipped config values | passed |
| `scripts/build.sh` zip holds the mod folder, no `selftest.lua` | passed |
| Popup and sound appear in game when a value drops to its threshold | passed |
| Warning plays one low beep, Critical two | passed |
| `debug = true` logs values, icons and beeps to `UE4SS.log` | passed |
| Warning and Critical popup for each of Health, Hunger, Thirst, Radiation at the thresholds | passed |
| Each level notifies once; re-arms after the value rises above the threshold or after death | selftest covers the logic; passed |
| `lua selftest.lua`: gear tiers at 20/10/5, one-shot per level, re-arm after repair or recharge and for a different item, collect and nesting of parts | passed |
| Gear warning comes back after the item is repaired above the threshold and drops again (Katana 15 %, 100 %, 15 %) | passed |
| Gear and vital warnings come back after death (Katana held at 15 %, Thirst below 30 % through death and respawn) | passed |
| Gear Warning popup and 1 beep for respirator filter, helmet, body armor, night vision battery, both weapon light batteries and muzzle brake (each forced to 15 %) | passed |
| Gear readings in game: weapons, helmet, armor, night vision battery (54 %), weapon light batteries (59 % and 90 %), muzzle brake (80 %), respirator filter (100 %) | passed |
| Flashlight battery reading and Warning popup | passed |
| Suppressor reading and Warning popup | passed |
| Laser battery reading and Warning popup | passed |
| Gear Warning, Critical and Failing popups with 1, 2 and 3 beeps (Katana durability forced to 15/8/4), no repeat on the next tick | passed |
| Old `SD-KranesVitalWarning` folder enabled: one-time popup with 2 beeps (real copy install) | passed |
| Gear warnings while playing as a co-op client | not tested |
| Renamed zip holds `SD-KranesStatusWarning`, no `selftest.lua`, `debug = false` | passed |
