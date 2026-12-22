# Pronoun Palace - Archipelago

An [Archipelago](https://archipelago.gg) multiworld randomizer for **Pronoun Palace**. Spells, characters and tiles become items that are shuffled across the multiworld, with Achievements, taking spells, bosses, meeting shadows and wins have become checks.

This repository has three parts that you need together:

- **The mod** (`archipelago.zip`) goes into the game's `mods` folder.
- **The APWorld** (`pronoun_palace.apworld`) goes into Archipelago, and is used to generate the multiworld.
- **Optionally, The Poptracker** (`pronoun_palace_tracker.zip`) goes into Poptracker, and is use to track the game.

## Install

### The mod (Only tested on windows, and Steam.)

1. Close Pronoun Palace (if its open).
2. If it doesnt exist, create a `mods` folder inside of your Pronoun Palace Installation. Unzip `archipelago.zip` into the `mods` folder next to the game, so you end up with `mods/archipelago/mod.json`, `mod.pck` and `cache.pck`. The usual place is `C:\SteamLibrary\steamapps\common\Pronoun Palace\mods\`.
3. Start the game. The bottom right corner should say it is modded.
4. Click **Play**. The **Archipelago** button is above Leaderboards.

Compatibility with other mods is untested and not currently planned.

### The APWorld

1. Tested with the Archipelago Launcher **0.6.8**. The options page needs 0.6.8 or newer.
2. Put `pronoun_palace.apworld` in Archipelago's `custom_worlds` folder, or double-click it and open with the Archipelago Launcher.
3. In the Launcher, open **Generate Template Options** to get a YAML, set it up (options below) and generate as usual.

## Playing

1. Click **Play**, then **Archipelago**.
2. Enter the server address, your slot name, and the password if there is one, then press **Connect**.
3. The first connection to a slot makes a fresh save called `AP - <slot> - <seed>`. Your normal save is never touched, and it comes back when you disconnect. Reconnecting to the same slot continues the same save.
4. The tutorial is skipped on Archipelago saves.

The **Apply traps** and **Tilesanity** boxes on the connection screen switch those features on or off for you without regenerating.

## How it works

**Items**
- Spells: nothing is available until it has been sent. The first spell choice of a run only offers spells you have received.
- Characters: every character except your starting one is an item (option: Characters as Items).
- Tiles: with Tilesanity, only wood tiles exist until special tiles are received.
- Traps and filler: traps hurt you when received. Small Heals heal you.

**Checks**
- Achievements and spell unlocks.
- Taking each spell.
- Wins as each character at each clearance.
- Bosses, and meeting and beating shadows.

**Goal** (option): beat a run, beat a run with several characters, or beat a run at a chosen clearance with several characters.

## YAML options

| Option | Default | What it does |
|---|---|---|
| Goal | beat_run | beat_run, beat_run_with_characters, or beat_run_at_difficulty_with_characters |
| Goal Character Count | 3 | How many characters you need a win with, for the two character goals |
| Clearance Goal | 4 | Clearance you have to pass for the difficulty goal. 0 is the lowest |
| Item Notifications | on | Pop-ups for items other players send you, with who sent them. Pop-ups can be missed, so use an Archipelago tracker or text client for exact information |
| Starting Character | lexicographer | The only character you can play at the start. Random picks any of them |
| Include the Hidden Character | off | Adds the hidden character and their checks. Choosing them as the starting character turns this on |
| Characters as Items | on | Other characters are items. If off, they unlock normally in the game |
| Clearance Checks | 4 | How many clearance levels count as checks per character |
| Shadow Checks | on | Meeting and beating shadows are checks |
| Disable Slur Submitted Check? | on | Removes the check for unlocking the JO Permit, which the game gives when you submit a slur. The item stays in the pool |
| Base/Starter Spells in Pool | off | Each character's starting spell becomes an item |
| Special Spells in Pool | off | Upgrade forms, gifts and caches become items |
| Standard Spells in Pool | off | The spells the game normally gives from the start become items |
| Starting Spells | 0 | How many random standard spells you start with. At 0 you start with none |
| Allow Duplicate Spells | off | A spell can be offered again after you take it. Offered spells you did not take always go back into the pool |
| Excluded Spells | none | Spells that are never controlled by the multiworld |
| Tilesanity | off | Only wood tiles at the start. Other tiles are items |
| Traps | off | Negative tiles are added as traps |
| Trap Percentage | 5 | How much of the filler becomes traps |
| Trap Types | all | Which traps can appear |
| Death Link | off | Share deaths with other Death Link players |
| Death Link Reverse Amnesty | 0 | How many Death Links you can ignore before one kills you |

## Known limits

- A base-spell item received during a run is not granted until your next run.
- If you have fewer than two spells unlocked, a spell choice may show for a moment or close by itself.
- Item pop-ups for items from other players can be missed if many arrive at once.

## Credits

- Archipelago client library: [GodotAP](https://github.com/EmilyV99/GodotAP) by EmilyV99, MIT licence, Copyright (c) 2024 EmilyV99. A modified copy is included in this mod. The licence text is in `GodotAP_LICENSE.txt`.
- Pronoun Palace is made by Cadence Petersen and Hazel Fackle, with music and audio made by RENREN. This is an unofficial fan mod.
- Archipelago: https://archipelago.gg

## Licence

MIT License
 
Copyright (c) 2026 A Wild Wooloo
 
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:
 
The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.
 
THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
