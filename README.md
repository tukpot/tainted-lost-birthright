# Tainted Lost Birthright

A mod for **The Binding of Isaac: Repentance+** that replaces Tainted Lost's Birthright. Instead of an extra life, it works like Sacred Orb with Spindown Dice rerolls:

- Quality 0 and 1 items are always rerolled, and quality 2 items are rerolled 33% of the time.
- Rerolling lowers the item's ID until it reaches an item Tainted Lost can normally find.
- Items that already showed up in the run are skipped, so rerolls don't give repeats.
- Quest items are never rerolled.

Other characters keep their normal Birthright.

## Installation

Download or clone this repository into the game's `mods` folder, so that `main.lua` ends up in `mods/tainted-lost-birthright/`:

```
git clone https://github.com/tukpot/tainted-lost-birthright.git
```

Then restart the game and check that the mod is enabled in the Mods menu.

REPENTOGON is not required. Made for Repentance+ v1.9.7.22.

## Known limitations

- A Birthright summoned with Lemegeton is not replaced, so it may still grant the original extra life.
- In co-op with other characters, or with Glitched Crown, the pedestal shows the original description until Tainted Lost picks it up.
