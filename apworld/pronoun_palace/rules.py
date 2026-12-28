from typing import Callable, Dict, List, Optional, Tuple

from .constants import (
    ACT_2_SPELLS, ACT_3_SPELLS, ACT_POWER, ACTS, ANY_WIN_SPELLS, CERULEAN, CHARACTER_SPELLS, FINAL_BOSS_POWER,
    POWER_CAP, UNLOCK_ACHIEVEMENT, WIN_POWER_PER_CLEARANCE,
)
from .data import ITEMS, LOCATIONS

Rule = Callable[[object], bool]

ACT_BOSSES = {0: ("elmer", "omelas"), 1: ("brutalist", "big_sister"), 2: ("bammon", "chimera")}
FINAL_BOSS = "nobody"


class Logic:

    def __init__(self, world) -> None:
        self.world = world
        self.player: int = world.player
        self.start: str = world.start_character
        self.lowest: int = world.level_set[0]
        self.locs = world.loc_by_key
        excluded = set(world.options.excluded_spells.value)
        self.spell_names = [i["name"] for i in ITEMS if i["kind"] == "spell" and i["key"] not in excluded]
        self.wins: Dict[Tuple[str, int], object] = {
            (loc["character"], loc["difficulty"]): self.locs[f'char_win:{loc["key"]}']
            for loc in LOCATIONS if loc["kind"] == "char_win" and world._location_enabled(loc)
        }

    def reach(self, state, location) -> bool:
        return state.can_reach_location(location.name, self.player)

    def power(self, need: int) -> Rule:
        need = min(need, int(len(self.spell_names) * POWER_CAP))
        if need <= 0:
            return lambda state: True
        return lambda state: state.count_from_list(self.spell_names, self.player) >= need

    def achievement(self, key: str):
        return self.locs.get(f"achievement:{key}")

    def set_rule(self, location, rule: Rule) -> None:
        if location is not None:
            location.access_rule = rule

    def can_play(self, char: str) -> Rule:
        world, player = self.world, self.player
        if char == self.start:
            return lambda state: True
        if char in world.gated_characters():
            item = world.character_item(char)
            return lambda state: state.has(item, player)
        if char == "lexicographer" and world.lexicographer_unlock():
            unlock = self.achievement(UNLOCK_ACHIEVEMENT.get(self.start)) or self.wins[(self.start, self.lowest)]
            return lambda state: self.reach(state, unlock)
        if char == "ex":
            others = [self.wins[(c, self.lowest)] for c in world.chars if c != "ex" and (c, self.lowest) in self.wins]
            return lambda state: all(self.reach(state, o) for o in others)
        unlock = self.achievement(UNLOCK_ACHIEVEMENT.get(char))
        target = unlock or self.wins[(self.start, self.lowest)]
        return lambda state: self.reach(state, target)

    def beat(self, char: str, clearance: int) -> Rule:
        above = [d for d in self.world.level_set if d >= clearance]
        if not above:
            return lambda state: False
        location = self.wins[(char, above[0])]
        return lambda state: self.reach(state, location)

    def anyone_beat(self, clearance: int) -> Rule:
        rules = [self.beat(c, clearance) for c in self.world.chars if c != "ex"]
        return lambda state: any(rule(state) for rule in rules)

    def everyone_beat(self, clearance: int) -> Rule:
        rules = [self.beat(c, clearance) for c in self.world.chars if c != "ex"]
        return lambda state: all(rule(state) for rule in rules)

    def build_acts(self) -> None:
        power = self.power
        reach_any = lambda state, keys: any(self.reach(state, self.locs[f"boss:{k}"]) for k in keys)
        self.in_act: Dict[int, Rule] = {
            0: power(ACT_POWER[0]),
            1: lambda state: power(ACT_POWER[1])(state) and reach_any(state, ACT_BOSSES[0]),
            2: lambda state: power(ACT_POWER[2])(state) and reach_any(state, ACT_BOSSES[1]),
        }
        for key, (act, _level) in ACTS.items():
            if key == FINAL_BOSS:
                self.set_rule(self.locs.get(f"boss:{key}"), lambda state: (
                    self.in_act[2](state) and reach_any(state, ACT_BOSSES[2]) and power(FINAL_BOSS_POWER)(state)))
            elif any(key in bosses for bosses in ACT_BOSSES.values()):
                self.set_rule(self.locs.get(f"boss:{key}"), lambda state, a=act: (
                    self.in_act[a](state) and power(ACT_POWER[a])(state)))
            else:
                for kind, extra in (("shadow_met", 0), ("shadow_beaten", 1)):
                    self.set_rule(self.locs.get(f"{kind}:{key}"), lambda state, a=act, e=extra: (
                        self.in_act[a](state) and power(3 + 3 * a + e)(state)))

    def build_wins(self) -> None:
        final = self.locs[f"boss:{FINAL_BOSS}"]
        for (char, clearance), location in self.wins.items():
            play = self.can_play(char)
            lower = [d for d in self.world.level_set if d < clearance]
            before = self.wins.get((char, lower[-1])) if lower else None
            need = self.power(FINAL_BOSS_POWER + WIN_POWER_PER_CLEARANCE * clearance)
            location.access_rule = lambda state, play=play, before=before, need=need: (
                play(state) and self.reach(state, final) and need(state)
                and (before is None or self.reach(state, before)))

    def build_achievements(self) -> None:
        power, put = self.power, lambda key, rule: self.set_rule(self.achievement(key), rule)
        first_win = lambda state: self.reach(state, self.wins[(self.start, self.lowest)])
        self.first_win = first_win
        put("first_run", lambda state: True)
        put("unlock_child", power(1))
        put("unlock_jubilist", first_win)
        put("unlock_addict", first_win)
        put("unlock_fisher", power(3))
        put("unlock_cryptologist", self.anyone_beat(1))
        put("linguistic_drift", power(3))
        put("quality_of_life_adjustment", power(8))
        put("read_full_phonebook", power(8))
        for n in range(3):
            put(f"unlock_act_{n + 1}_champions", self.in_act[n])
        put("good", self.everyone_beat(0))
        put("plusgood", self.everyone_beat(CERULEAN))
        required = [k for k in (
            "unlock_child", "unlock_jubilist", "unlock_fisher", "unlock_addict", "unlock_cryptologist", "first_run",
            "quality_of_life_adjustment", "linguistic_drift", "unlock_act_1_champions", "unlock_act_2_champions",
            "unlock_act_3_champions", "read_full_phonebook", "good", "plusgood") if self.achievement(k)]
        put("doubleplusgood", lambda state: all(self.reach(state, self.achievement(k)) for k in required))

    def build_spells(self) -> None:
        player = self.player
        excluded = set(self.world.options.excluded_spells.value)
        for item in ITEMS:
            if item["kind"] == "spell" and item["key"] not in excluded:
                self.locs[f'spell_take:{item["key"]}'].access_rule = lambda state, n=item["name"]: state.has(n, player)
        rules: Dict[str, Rule] = {}
        for char, (first, cerulean) in CHARACTER_SPELLS.items():
            if char in self.world.chars:
                rules[first] = self.beat(char, 0)
                rules[cerulean] = self.beat(char, CERULEAN)
        rules["political_compass"] = self.anyone_beat(CERULEAN)
        rules["red_tape"] = self.anyone_beat(9)
        rules["skinner_box"] = lambda state: self.reach(state, self.locs[f"boss:{FINAL_BOSS}"])
        rules["draft_card"] = self.in_act[0]
        rules.update({k: self.first_win for k in ANY_WIN_SPELLS})
        rules.update({k: self.in_act[1] for k in ACT_2_SPELLS})
        rules.update({k: self.in_act[2] for k in ACT_3_SPELLS})
        for loc in LOCATIONS:
            if loc["kind"] == "spell_unlock":
                self.set_rule(self.locs.get(f'spell_unlock:{loc["key"]}'), rules.get(loc["key"], self.in_act[0]))

    def build_goal(self) -> None:
        world, options = self.world, self.world.options
        goal = int(options.goal)
        if goal == 2:
            clearance, needed = int(options.goal_difficulty), world.goal_count
        else:
            clearance, needed = self.lowest, (1 if goal == 0 else world.goal_count)
        targets = [self.wins[(c, clearance)] for c in world.chars if (c, clearance) in self.wins]
        victory = world.multiworld.get_location("Victory", self.player)
        victory.access_rule = lambda state: sum(1 for t in targets if self.reach(state, t)) >= needed
        world.multiworld.completion_condition[self.player] = lambda state: state.has("Victory", self.player)

    def apply(self) -> None:
        self.build_acts()
        self.build_wins()
        self.build_achievements()
        self.build_spells()
        self.build_goal()
