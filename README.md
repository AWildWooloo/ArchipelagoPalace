# Pronoun Palace - Archipelago

An unofficial [Archipelago](https://archipelago.gg) multiworld randomizer for **Pronoun Palace**. Spells, characters and special tiles become items that are shuffled between worlds. Achievements, spell picks, bosses, shadows and wins become checks.

There are three parts:

| Folder | What it is | Where it goes |
|---|---|---|
| `mod/` | The game mod, packed as `archipelago.zip` | The game's `mods` folder |
| `apworld/` | The Archipelago world, zipped as `pronoun_palace.apworld` | Archipelago's `custom_worlds` folder |
| `tracker/` | An optional PopTracker pack | PopTracker's `packs` folder |

## Install

### The mod

1. Close Pronoun Palace.
2. Unzip `archipelago.zip` into the game's `mods` folder, so that you have `mods/archipelago/mod.json`, `mod.pck` and `cache.pck`. For the Steam version this is usually `C:\SteamLibrary\steamapps\common\Pronoun Palace\mods\`. If there is no `mods` folder, create one.
3. Start the game. The bottom right corner should say it is modded.
4. Click **Play**. The **Archipelago** button is above Leaderboards.

Compatibility with other mods is untested.

### The APWorld

1. Use Archipelago **0.6.8** or newer. That is the version it was tested on, and the options page needs it.
2. Put `pronoun_palace.apworld` in the `custom_worlds` folder, or double-click it with the Archipelago Launcher.
3. In the Launcher, open **Generate Template Options**, fill in the YAML and generate as usual.

### The tracker

Put the pack in PopTracker's `packs` folder and pick **Pronoun Palace**. There are four layouts: Vertical, Horizontal, Map Only and Items Only.

## Playing

1. Click **Play**, then **Archipelago**.
2. Enter the server address, your slot name and the password if there is one, then press **Connect**.
3. The first connection to a slot makes a new save called `AP - <slot> - <seed>`. Your normal save is not touched. Connecting to the same slot again continues the same save.

The **Apply traps** and **Tilesanity** boxes on the connection screen turn those features on or off for you without regenerating.

## What is randomized

**Items**
- Spells. Nothing is available until it has been sent. The first spell choice of a run only offers spells you have received.
- Characters. Every character except your starting one is an item.
- Tiles. With Tilesanity, only wood tiles exist until special tiles are received.
- Traps hurt you when received. Small Heals heal you.

**Checks**
- Achievements and spell unlocks.
- Taking each spell.
- Wins with each character at each included clearance.
- Bosses, and meeting and beating shadows.

**Goal**: beat a run, beat a run with several characters, or beat a run at a set clearance with several characters.

The logic follows the game's own order: win a run, then the act 1, 2 and 3 bosses, then the final boss. Each step needs the spells and clearances that reach it.

## YAML options

| Option | Default | What it does |
|---|---|---|
| Goal | beat_run | beat_run, beat_run_with_characters or beat_run_at_difficulty_with_characters |
| Goal Character Count | 3 | Characters you need a win with, for the two character goals |
| Clearance Goal | 4 | Clearance you have to pass for the clearance goal. 0 is the lowest |
| Item Notifications | on | Pop-ups for items other players send you. They can be missed, so use a tracker or the text client for exact information |
| Starting Character | lexicographer | The only character you can play at the start. Random picks any character, Random Included picks from your included characters |
| Include the Hidden Character | off | Adds the hidden character and their checks. Choosing them as your starting character turns this on |
| Characters as Items | on | Other characters are items. If off, they unlock normally in the game |
| Included Characters | all | Only these characters get checks. Empty means all six regular characters. Your starting character is always included |
| Clearance Checks | 4 | How many clearance levels count as checks per character |
| Included Clearances | none | An exact list of clearances to use instead of the count above. The game opens them for you, so you can go straight to Cerulean and then Green |
| Shadow Checks | on | Meeting and beating shadows are checks |
| Disable Slur Submitted Check? | on | Removes the check for the JO Permit, which the game gives when you submit a slur. The item stays in the pool |
| Include Skinner Box Check? | off | Adds the Skinner Box achievement as a check |
| Include 500 Unique Words Check? | off | Adds the Quality of Life Adjustment achievement as a check |
| Base/Starter Spells in Pool | off | Each character's starting spell becomes an item |
| Special Spells in Pool | off | Upgrade forms, gifts and caches become items |
| Standard Spells in Pool | off | The spells the game normally gives from the start become items |
| Starting Spells | 0 | How many random standard spells you start with |
| Allow Duplicate Spells | off | A spell can be offered again after you take it. Spells you were offered but did not take always go back into the pool |
| Excluded Spells | none | Spells that are never controlled by the multiworld |
| Tilesanity | off | Only wood tiles at the start. Other tiles are items |
| Traps | off | Negative tiles are added as traps |
| Trap Percentage | 5 | How much of the filler becomes traps |
| Trap Types | all | Which traps can appear |
| Death Link | off | Share deaths with other Death Link players |
| Death Link Reverse Amnesty | 0 | How many Death Links you can ignore before one kills you |

Good, Plusgood and Doubleplusgood are only included when every character is included and the clearances start at the lowest and have no gaps.

## Known limits

- A base-spell item received during a run is not granted until your next run.
- With fewer than two spells unlocked, a spell choice may flash or close by itself.
- Item pop-ups can be missed if many arrive at once.

## Credits

- [GodotAP](https://github.com/EmilyV99/GodotAP) by EmilyV99, MIT licence, Copyright (c) 2024 EmilyV99. A modified copy is included in the mod. Its licence is in `GodotAP_LICENSE.txt`.
- Pronoun Palace is made by Cadence Petersen and Hazel Fackler, with music and sound design by RENREN. This is an unofficial fan mod.
- [Archipelago](https://archipelago.gg)

## Licence

MIT, Copyright (c) 2026 A Wild Wooloo. See `LICENSE`. This covers the mod, apworld and tracker code, not the game's own art or content. [GodotAP](https://github.com/EmilyV99/GodotAP) keeps its own MIT licence.
