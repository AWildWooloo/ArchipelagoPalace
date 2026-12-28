from typing import Dict, List

from BaseClasses import Item, ItemClassification, Location, Region, Tutorial
from worlds.AutoWorld import WebWorld, World

from .constants import (
    ALL_CHARACTER_ACHIEVEMENTS, CHARACTER_SPELLS, CLEARANCE_NAMES, CLEARANCE_NEEDED, STARTING_CHARACTER,
)
from .data import DATA, GAME_NAME, ITEM_NAME_TO_ID, ITEMS, LOCATION_NAME_TO_ID, LOCATIONS, SPELL_KINDS
from .options import OPTION_GROUPS, PronounPalaceOptions
from .rules import Logic

SECRET_CHARACTERS = DATA["secret_characters"]
REGULAR_CHARACTERS = [c for c in DATA["characters"] if c not in SECRET_CHARACTERS]

ITEM_CLASSIFICATION = {
    "spell": ItemClassification.progression,
    "character": ItemClassification.progression,
    "base_spell": ItemClassification.useful,
    "special_spell": ItemClassification.useful,
    "standard_spell": ItemClassification.useful,
    "tile": ItemClassification.useful,
    "trap": ItemClassification.trap,
    "filler": ItemClassification.filler,
}


class PronounPalaceItem(Item):
    game = GAME_NAME


class PronounPalaceLocation(Location):
    game = GAME_NAME


class PronounPalaceWeb(WebWorld):
    option_groups = OPTION_GROUPS
    tutorials = [Tutorial("Setup", "Setting up Pronoun Palace for Archipelago.", "English",
                          "setup_en.md", "setup/en", ["Pronoun Palace AP"])]


class PronounPalaceWorld(World):
    game = GAME_NAME
    web = PronounPalaceWeb()
    options_dataclass = PronounPalaceOptions
    options: PronounPalaceOptions
    item_name_to_id = ITEM_NAME_TO_ID
    location_name_to_id = LOCATION_NAME_TO_ID
    topology_present = False

    def generate_early(self) -> None:
        self._choose_start_character()
        self._choose_characters()
        self._choose_clearances()
        self._prioritise_big_checks()
        self._place_early_spell()

    def _choose_start_character(self) -> None:
        options = self.options
        key = options.starting_character.current_key
        if key == "random_included":
            listed = set(options.included_characters.value)
            key = self.random.choice([c for c in REGULAR_CHARACTERS if not listed or c in listed])
        self.start_character = "ex" if key == "hidden_character" else key
        if self.start_character in SECRET_CHARACTERS:
            options.include_ex.value = 1

    def _choose_characters(self) -> None:
        listed = set(self.options.included_characters.value)
        self.chars = [c for c in REGULAR_CHARACTERS if not listed or c in listed or c == self.start_character]
        self.all_characters_included = len(self.chars) == len(REGULAR_CHARACTERS)
        if self.options.include_ex:
            self.chars += SECRET_CHARACTERS
        self.goal_count = min(int(self.options.goal_character_count), len(self.chars))

    def _choose_clearances(self) -> None:
        options = self.options
        listed = sorted(CLEARANCE_NAMES.index(n) for n in options.included_clearances.value)
        self.level_set = listed or list(range(int(options.clearance_checks)))
        if options.goal == 2 and int(options.goal_difficulty) not in self.level_set:
            self.level_set = sorted(self.level_set + [int(options.goal_difficulty)])
        self.levels = max(self.level_set) + 1

    def _prioritise_big_checks(self) -> None:
        priority = self.options.priority_locations.value
        for loc in LOCATIONS:
            if not self._location_enabled(loc):
                continue
            kind, key = loc["kind"], loc["key"]
            if (kind == "boss"
                    or (kind == "char_win" and loc["difficulty"] == self.level_set[0])
                    or (kind == "achievement" and (key.startswith("unlock_") or key in ALL_CHARACTER_ACHIEVEMENTS))):
                priority.add(loc["name"])

    def _place_early_spell(self) -> None:
        spells = self._spell_names()
        if spells:
            self.multiworld.early_items[self.player][self.random.choice(spells)] = 1

    def _spell_names(self) -> List[str]:
        excluded = set(self.options.excluded_spells.value)
        return [i["name"] for i in ITEMS if i["kind"] == "spell" and i["key"] not in excluded]

    def _clearance_needed(self, loc: dict):
        if loc["kind"] in ("spell_unlock", "achievement"):
            return CLEARANCE_NEEDED.get(loc["key"])
        return None

    def _location_enabled(self, loc: dict) -> bool:
        kind, key, options = loc["kind"], loc["key"], self.options
        if kind == "char_win":
            return loc["character"] in self.chars and loc["difficulty"] in self.level_set
        if kind == "spell_unlock" and any(key in CHARACTER_SPELLS[c] for c in CHARACTER_SPELLS if c not in self.chars):
            return False
        if kind == "achievement" and key in ALL_CHARACTER_ACHIEVEMENTS and (
                not self.all_characters_included or self.level_set != list(range(len(self.level_set)))):
            return False
        need = self._clearance_needed(loc)
        if need is not None and need >= self.levels:
            return False
        if kind in ("shadow_met", "shadow_beaten"):
            return bool(options.shadow_checks)
        if kind == "spell_unlock" and key == "jo_permit":
            return not options.disable_slur_check
        if kind == "spell_unlock" and key == "skinner_box":
            return bool(options.include_skinner_box)
        if kind == "achievement" and key == "quality_of_life_adjustment":
            return bool(options.include_unique_words)
        return True

    def create_regions(self) -> None:
        menu = Region("Menu", self.player, self.multiworld)
        palace = Region("Palace", self.player, self.multiworld)
        self.multiworld.regions += [menu, palace]
        menu.connect(palace)
        self.loc_by_key: Dict[str, PronounPalaceLocation] = {}
        for loc in LOCATIONS:
            if self._location_enabled(loc):
                location = PronounPalaceLocation(self.player, loc["name"], loc["id"], palace)
                palace.locations.append(location)
                self.loc_by_key[f'{loc["kind"]}:{loc["key"]}'] = location
        victory = PronounPalaceLocation(self.player, "Victory", None, palace)
        victory.place_locked_item(PronounPalaceItem("Victory", ItemClassification.progression, None, self.player))
        palace.locations.append(victory)

    def set_rules(self) -> None:
        Logic(self).apply()

    def gated_characters(self) -> List[str]:
        if not self.options.character_unlocks:
            return []
        return [c for c in self.chars if c != self.start_character]

    def lexicographer_unlock(self) -> bool:
        return self.start_character != STARTING_CHARACTER and not self.options.character_unlocks

    def character_item(self, char: str) -> str:
        return next(i["name"] for i in ITEMS if i["kind"] == "character" and i["key"] == char)

    def create_item(self, name: str) -> PronounPalaceItem:
        data = next(i for i in ITEMS if i["name"] == name)
        return PronounPalaceItem(name, ITEM_CLASSIFICATION[data["kind"]], data["id"], self.player)

    def _wanted(self, item: dict) -> bool:
        options, kind = self.options, item["kind"]
        if kind in SPELL_KINDS and item["key"] in set(options.excluded_spells.value):
            return False
        if kind == "character":
            return item["key"] in self.gated_characters()
        if kind == "base_spell":
            return bool(options.base_spells) and item.get("character") in self.chars
        return {
            "spell": True,
            "special_spell": bool(options.special_spells),
            "standard_spell": bool(options.standard_spells),
            "tile": bool(options.tilesanity),
        }.get(kind, False)

    def create_items(self) -> None:
        options = self.options
        wanted = [self.create_item(i["name"]) for i in ITEMS if self._wanted(i)]
        standard_names = {i["name"] for i in ITEMS if i["kind"] == "standard_spell"}
        standard = [i for i in wanted if i.name in standard_names]
        pool = [i for i in wanted if i.name not in standard_names]
        for item in self.random.sample(standard, min(int(options.starting_spells), len(standard))):
            self.multiworld.push_precollected(item)
            standard.remove(item)
        pool += standard
        remaining = len(self.multiworld.get_unfilled_locations(self.player)) - len(pool)
        assert remaining >= 0, "Pronoun Palace: more items than locations"
        traps = [i["name"] for i in ITEMS if i["kind"] == "trap" and i["key"] in options.trap_types.value]
        trap_count = round(remaining * int(options.trap_percentage) / 100) if options.traps and traps else 0
        pool += [self.create_item(self.random.choice(traps)) for _ in range(trap_count)]
        pool += [self.create_item(self.get_filler_item_name()) for _ in range(remaining - trap_count)]
        self.multiworld.itempool += pool

    def get_filler_item_name(self) -> str:
        return "Small Heal"

    def fill_slot_data(self) -> dict:
        o = self.options
        return {
            "data_version": DATA["version"],
            "goal": int(o.goal),
            "goal_character_count": self.goal_count,
            "goal_difficulty": int(o.goal_difficulty),
            "include_ex": bool(o.include_ex),
            "gated_characters": self.gated_characters(),
            "start_character": self.start_character,
            "lexicographer_unlock": f"unlock_{self.start_character}" if self.lexicographer_unlock() else "",
            "clearance_checks": self.levels,
            "clearance_levels": self.level_set,
            "included_characters": self.chars,
            "shadow_checks": bool(o.shadow_checks),
            "disable_slur_check": bool(o.disable_slur_check),
            "include_skinner_box": bool(o.include_skinner_box),
            "include_unique_words": bool(o.include_unique_words),
            "base_spells": bool(o.base_spells),
            "special_spells": bool(o.special_spells),
            "standard_spells": bool(o.standard_spells),
            "allow_duplicates": bool(o.allow_duplicates),
            "excluded_spells": sorted(o.excluded_spells.value),
            "tilesanity": bool(o.tilesanity),
            "traps": bool(o.traps),
            "item_notifications": int(o.item_notifications),
            "death_link": bool(o.death_link),
            "death_link_amnesty": int(o.death_link_amnesty),
        }
