# SD-KranesVitalWarning tests

Game 0.8.0, Linux Proton.

| Case | Result |
|---|---|
| `lua selftest.lua`: threshold levels at and around 50/25 (Health, Radiation) and 30/15 (Hunger, Thirst), nil reading, partial config, shipped config values | passed |
| `scripts/build.sh` zip holds the mod folder, no `selftest.lua` | passed |
| Popup and sound appear in game when a value drops to its threshold | passed |
| Warning plays one low beep, Critical two | passed |
| `debug = true` logs values, icons and beeps to `UE4SS.log` | passed |
| Warning and Critical popup for each of Health, Hunger, Thirst, Radiation at the thresholds | Health Warning and Critical, Hunger Warning passed; rest not tested |
| Each level notifies once; re-arms after the value rises above the threshold or after death | selftest covers the logic; in game re-arm after rising passed (Health), after death not tested |
