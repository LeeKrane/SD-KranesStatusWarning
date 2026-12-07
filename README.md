# SD-KranesVitalWarning

UE4SS Lua mod for SurrounDead that warns you when Health, Hunger, Thirst or Radiation run low: a popup in the game's notification area plus a sound using the game's own audio. Source in `mods/SD-KranesVitalWarning`.

![A critical Thirst warning popup on the right side of the screen](showcase.jpg)

## Requirements

SurrounDead 0.8.0 and UE4SS 4.0.0. Client-side only: it reads your own character and changes nothing for other players.

## What it does

Each value is watched on its own. When it drops to or below a threshold, a popup and a sound play.

| Value | Warning (yellow) | Critical (red) |
|---|---|---|
| Health | 50 % | 25 % |
| Radiation | 50 % | 25 % |
| Hunger | 30 % | 15 % |
| Thirst | 30 % | 15 % |

- Each level notifies exactly once. Warning is announced when the value drops to its Warning threshold, Critical when it drops to its Critical threshold. A level is armed again when the value rises back above that level's threshold, or when you die. Warning plays one low beep, Critical two.
- Radiation: 100 % is clean, as in the game.
- One-time messages for radiation sickness, bleeding, heavy bleeding, broken bone and infection (single player and host only).
- No warnings in the first 10 s after loading or respawning.

## Install

Unzip a release archive into `Binaries/Win64/ue4ss/Mods/` (it contains the `SD-KranesVitalWarning` folder), or copy `mods/SD-KranesVitalWarning` from this repo there (keep the folder name, `enabled.txt` inside; deleting it turns the mod off).

## Settings

`Scripts/config.lua`: thresholds, sound on/off, volume, colours, language (`auto`, `de`, `en`), `debug` for verbose lines in `UE4SS.log`. Restart the game after a change. If Hunger and Thirst read the wrong way round (the value falls after eating), set `invertHungerThirst = true`.

## Status

Threshold and once-per-level logic are checked by `selftest.lua`. In-game behaviour (popup position, sound) is listed in `TESTING.md`.

## Tests

Run `lua selftest.lua` inside `mods/SD-KranesVitalWarning/Scripts`.

## License

MIT, see `LICENSE`.