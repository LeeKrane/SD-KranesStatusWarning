# Krane's Status Warning

> **Upgrading from Vital Warning? Delete the SD-KranesVitalWarning folder in Mods/ first, or every warning shows twice.**

UE4SS Lua mod for SurrounDead that warns you when Health, Hunger, Thirst or Radiation run low, or when your equipped gear is about to wear out or run out of battery: a popup in the game's notification area plus a sound using the game's own audio. Source in `mods/SD-KranesStatusWarning`.

![A critical Thirst warning popup on the right side of the screen](showcase.jpg)

## Requirements

SurrounDead 0.8.0 and UE4SS 4.0.0. Client-side only.

## What it does

### Vitals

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

### Gear

Watched items:

- Equipped primary, secondary, sidearm and melee weapons, helmet and body armor.
- Attachments on equipped weapons with wear, such as a suppressor or muzzle brake.
- Batteries in the flashlight, the helmet night vision goggles and weapon lights and lasers.
- The respirator's radiation filter.

The popup names the item as the game does. Parts show their holder in brackets, for example "Battery (Special Operations Night Vision Goggles)".

| Level | At | Colour | Beeps |
|---|---|---|---|
| Warning | 20 % | yellow | 1 |
| Critical | 10 % | red | 2 |
| Failing | 5 % | red | 3 |

- Same beep sound and volume as the vital warnings.
- Each level shows once per item. It re-arms when you equip a different item, repair or recharge it above that level, or die.

### Old Vital Warning folder

If the old `SD-KranesVitalWarning` folder is still enabled, the mod shows a one-time red popup telling you to delete it.

## Install

Unzip a release archive into `Binaries/Win64/ue4ss/Mods/` (it contains the `SD-KranesStatusWarning` folder), or copy `mods/SD-KranesStatusWarning` from this repo there (keep the folder name, `enabled.txt` inside; deleting it turns the mod off).

## Settings

`Scripts/config.lua`: thresholds, gear warnings on/off (`gearWarnings`) and their levels (`gearWarnAt = 20`, `gearCriticalAt = 10`, `gearFailingAt = 5`), sound on/off, volume, colours, language (`auto`, `de`, `en`), `debug` for verbose lines in `UE4SS.log`. Restart the game after a change. If Hunger and Thirst read the wrong way round (the value falls after eating), set `invertHungerThirst = true`.

## Status

Threshold, gear level and once-per-level logic are checked by `selftest.lua`. In-game behaviour (popup position, sound, gear readings) is listed in `TESTING.md`.

## Tests

Run `lua selftest.lua` inside `mods/SD-KranesStatusWarning/Scripts`.

## License

MIT, see `LICENSE`.