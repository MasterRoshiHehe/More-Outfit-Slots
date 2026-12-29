# More Outfit Slots

A phone app for the story mode of **Leonida** that saves what you are wearing into the wardrobe's own outfit rows:
Workout Wear, Swimwear, Bathrobe, Underwear and Nightwear.

> **This is vibecoded.** All of the code was written by Claude (Anthropic's AI). MasterRoshiHehe decided what it should do
> and tried it in the game. No human has reviewed it line by line.

> **Not affiliated with the rightful copyright owners.** Unofficial, free fan project. The names and content of Leonida belong
> to their owners, who reserve all rights to them. No game files are included. Offline story mode only.

## How to use it

1. Put on the outfit you want to keep.
2. Open **Outfit Slots** on the phone and pick a row.
3. Press **A** twice on **Save**. The first press only arms the button for 3 seconds, so you can't do it by accident.

**Reset** gives a row the game's own outfit back, also with two presses. It works for Lucia and Jason, each with their own rows.
Story outfits are left alone.

## You need

| What | Version |
|---|---|
| Leonida, Xbox Series version, running on PC through a runtime | **1.0.2.1** |
| [VISE](https://github.com/letilav0/VISE) | played on **0.9.10** and **1.0.0**. **1.2.0** loads it without errors |
| [phone-kit](https://github.com/dazacode/phone-kit) | **0.3.0**. It takes at most 8 apps |

## Install

1. Close the game and **back up your save**: this app changes it.
2. Download the zip from this page's **Releases** and copy its `scripts` folder into your VISE folder (the folder with `vise_core.dll` in it).

To remove it, use **Reset** on the rows you changed, then delete `scripts\outfit_slots.luau` and
`scripts\phone_kit\apps\outfit-slots`. Rows you don't reset keep your outfit.

## Good to know

- **State:** saving works in game. Reset is not confirmed. Neither is whether the game itself uses your outfit at the gym,
  in the water or in bed.
- If you save a look without a top or bottom, the game may fill the gap with its own hoodie or trousers when you put it on.

## How it works

It has no hooks and touches no game memory. Each row points at an outfit slot the game keeps for every character. The app fills that
slot with the same game functions the game uses.

## Tests

`test/run.sh` (needs [luau](https://github.com/luau-lang/luau/releases)) and `node test/app.test.js` (needs `jsdom`). Both run without the
game.

## Settings for mods by others

The version is the one it is played with. Others may work too. Close the game before you change an `.ini`.

| Mod | What happens | Settings |
|---|---|---|
| [phone-kit](https://github.com/dazacode/phone-kit) (0.3.0) | It puts the app on the phone. | At most 8 apps fit. Remove one if this one does not show |
| [Leonida Outfitters](https://github.com/SirReborn/leonida-outfitters) (2.3.3, version Immersive) | You can save its clothes in a row too. | In `WardrobeStudio.ini`: `keep_saved=1`, so that the game does not empty an outfit with a piece you don't own |

## Works together with

- **[Immersive Showers](https://github.com/MasterRoshiHehe/Immersive-Showers)**: If the Bathrobe outfit is left empty after a shower, Reset in More Outfit Slots can bring it back. Optional.

## My other Leonida mods

- [Immersive Bodies](https://github.com/MasterRoshiHehe/Immersive-Bodies): CBBE bodies with physics, soft breasts, muscles that grow and body presets
- [Immersive Clothing](https://github.com/MasterRoshiHehe/Immersive-Clothing): keeps clothes out of her body and out of each other
- [Open RaceMenu Port](https://github.com/MasterRoshiHehe/Open-RaceMenu-Port): a character editor and outfit menu
- [Immersive Keep Outfit](https://github.com/MasterRoshiHehe/Immersive-Keep-Outfit): she keeps her outfit after loading and after missions
- [Immersive Hair Growth](https://github.com/MasterRoshiHehe/Immersive-Hair-Growth): hair that grows with time
- [Immersive Gym Training](https://github.com/MasterRoshiHehe/Immersive-Gym-Training): each exercise trains its own muscles
- [Immersive Needs](https://github.com/MasterRoshiHehe/Immersive-Needs): hunger and thirst
- [Immersive Showers](https://github.com/MasterRoshiHehe/Immersive-Showers): a free camera in the shower, her own spoken lines, and a towel afterwards
- [Immersive Undress](https://github.com/MasterRoshiHehe/Immersive-Undress): clothes off and on in layers from the wheel, with animations
- [Immersive Shop Hours](https://github.com/MasterRoshiHehe/Immersive-Shop-Hours): shops close at night
- [Immersive Mod Wheel](https://github.com/MasterRoshiHehe/Immersive-Mod-Wheel): a MODS tab in the game's own wheel
- [Immersive Skate](https://github.com/MasterRoshiHehe/Immersive-Skate): Skate 3 skateboarding, with the board as a weapon too
- [Immersive OStim](https://github.com/MasterRoshiHehe/Immersive-OStimLeonida): OStimGTA with the game's own look and controls (adults only)

## Credits

- **letilav0**: [VISE](https://github.com/letilav0/VISE).
- **dazacode**: [phone-kit](https://github.com/dazacode/phone-kit).
- **MasterRoshiHehe**: idea, decisions and playtesting. **Claude**: code and text.

## Licence

MIT, see [LICENSE](LICENSE). It covers this app, not the game.
