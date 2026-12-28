class_name APDataBuilder extends RefCounted

const OUT_PATH := "res://mods/archipelago/ap_data.json"
const FLAG_PATH := "res://mods/archipelago/build_data.flag"
const GAME_NAME := "Pronoun Palace"
const DATA_VERSION := 1

const ITEM_BASE := 7700000
const LOCATION_BASE := 7800000
const ITEM_RANGES := {
	"spell": 0, "base_spell": 100, "tile": 200, "trap": 300, "filler": 400, "special_spell": 500,
	"standard_spell": 600, "character": 700,
}
const SPECIAL_SPELLS: Array[String] = [
	"warfarin", "type_o", "wax_letter_stamp", "silver_letter_opener", "gift_puzzle",
	"gift_defense", "miracle_cache_enhancing", "miracle_cache_puzzle", "miracle_cache_defense",
	"scalpel", "reinforced_fishing_rod", "salt_and_pepper", "inf13", "wine_bottle",
	"red_stained_letter", "replacement_character",
]
const LOCATION_RANGES := {
	"achievement": 0, "spell_unlock": 100, "spell_take": 200,
	"char_win": 300, "boss": 500, "shadow_met": 600, "shadow_beaten": 700,
}
const RANGE_SIZE := 100
const ALTERNATE_BOSSES: Array[String] = ["omelas", "big_sister", "chimera"]

const TRAP_CANDIDATES: Array[String] = [
	"acid", "bleed", "bruise", "cursed", "poison", "poop", "virus", "gunk", "haze",
]
const TILE_EXCLUDED: Array[String] = ["default", "queue", "mimic", "shadow", "varnished", "archived"]

const ACRONYMS := {
	"c4": "C4", "mba": "MBA", "ssn": "SSN", "esp": "ESP", "dna": "DNA", "jo": "JO",
	"id": "ID", "ex": "EX", "bug13": "Bug13", "inf13": "Inf13", "ix": "IX", "npcs": "NPCs",
}
const PRETTY_OVERRIDES := {
	"cats_cradle": "Cat's Cradle",
	"brutalist": "the Brutalist",
	"nobody": "Nobody",
}
const NAME_OVERRIDES := {
	"unlock_act_1_champions": "Act 1 Champions",
	"unlock_act_2_champions": "Act 2 Champions",
	"unlock_act_3_champions": "Act 3 Champions",
	"unlock_child": "Unlock the Child",
	"unlock_jubilist": "Unlock the Jubilist",
	"unlock_fisher": "Unlock the Fisher",
	"unlock_addict": "Unlock the Addict",
	"unlock_cryptologist": "Unlock the Cryptologist",
	"read_full_phonebook": "Read the Full Phonebook",
	"quality_of_life_adjustment": "Quality of Life Adjustment",
	"good": "Good", "plusgood": "Plusgood", "doubleplusgood": "Doubleplusgood",
}


static func build_if_requested() -> void:
	if not OS.has_feature("editor") or not FileAccess.file_exists(FLAG_PATH):
		return
	var ok := build()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FLAG_PATH))
	print("[AP-Mod] ap_data.json build %s" % ("OK" if ok else "FAILED"))


static func build() -> bool:
	var old := _load_existing()
	var items: Array[Dictionary] = []
	var locations: Array[Dictionary] = []

	var spells: Array[String] = []
	for spell in Achievements.SPELL:
		if spell not in Globals.STEAM_ONLY_SPELLS:
			spells.append(spell)

	var characters: Array[String] = []
	characters.assign(Globals.CHARACTER_ORDER)

	for spell in spells:
		items.append({kind = "spell", key = spell, name = _pretty(spell)})

	var base_spells: Array[String] = []
	for character in characters:
		for spell in Globals.CHARACTER_SPELLS[character]:
			if spell not in base_spells:
				base_spells.append(spell)
				items.append({kind = "base_spell", key = spell, name = _pretty(spell), character = character})

	for spell in SPECIAL_SPELLS:
		items.append({kind = "special_spell", key = spell, name = _pretty(spell)})

	var taken := {}
	for spell in spells:
		taken[spell] = true
	for spell in SPECIAL_SPELLS:
		taken[spell] = true
	for spell in base_spells:
		taken[spell] = true
	for spell in Globals.SPELL_POOL:
		if taken.has(spell) or spell in Globals.HIDDEN_SPELLS or spell in Globals.STEAM_ONLY_SPELLS:
			continue
		if spell in Achievements.SPELL or Globals.SPELL_POOL[spell] <= 0.0:
			continue
		items.append({kind = "standard_spell", key = spell, name = _pretty(spell)})
	if Globals.SPELL_POOL.has("fingernail"):
		items.append({kind = "standard_spell", key = "fingernail", name = "Fingernail"})

	for character in Achievements.CHARACTER_LOCKING:
		items.append({kind = "character", key = character, name = "%s (Character)" % _pretty(character),
				achievement = Achievements.CHARACTER_LOCKING[character]})

	items.append({kind = "character", key = "lexicographer", name = "Lexicographer (Character)", achievement = ""})

	var tile_keys: Array[String] = ["plastic"]
	for status in Globals.TileStatus.values():
		if status not in TILE_EXCLUDED and status not in TRAP_CANDIDATES and status not in tile_keys:
			tile_keys.append(status)
	for status in tile_keys:
		items.append({kind = "tile", key = status, name = "%s Tiles" % _pretty(status)})

	for status in TRAP_CANDIDATES:
		items.append({kind = "trap", key = status, name = "%s Trap" % _pretty(status)})

	items.append({kind = "filler", key = "small_heal", name = "Small Heal"})

	for id in Achievements.SINGLE_ACHIEVEMENTS:
		if id in Achievements.STEAM_ONLY:
			continue
		locations.append({kind = "achievement", key = id, name = "Achievement: %s" % _achievement_name(id)})

	for spell in spells:
		locations.append({kind = "spell_unlock", key = spell, name = "Unlock %s" % _pretty(spell)})
	for spell in spells:
		locations.append({kind = "spell_take", key = spell, name = "Take %s" % _pretty(spell)})

	for character in characters:
		for difficulty in Globals.DIFFICULTY_COUNT:
			locations.append({
				kind = "char_win", key = "%s:%d" % [character, difficulty],
				name = "Beat a Run as %s (Clearance %d)" % [_pretty(character), difficulty],
				character = character, difficulty = difficulty,
				secret = character in Globals.SECRET_CHARACTERS,
			})

	var bosses: Array[String] = []
	for boss in Enemies.BOSSES:
		if boss not in Enemies.BETA_ENEMIES or boss in ALTERNATE_BOSSES:
			bosses.append(boss)
			locations.append({kind = "boss", key = boss, name = "Defeat %s" % _pretty(boss)})

	var shadows := {}
	for base in Enemies.SHADOWS:
		shadows[base] = Enemies.SHADOWS[base]
		locations.append({kind = "shadow_met", key = base, name = "Meet the Shadow of %s" % _pretty(base),
				shadow = Enemies.SHADOWS[base]})
	for base in Enemies.SHADOWS:
		locations.append({kind = "shadow_beaten", key = base, name = "Defeat the Shadow of %s" % _pretty(base),
				shadow = Enemies.SHADOWS[base]})

	_assign_ids(items, old.get("items", []), ITEM_BASE, ITEM_RANGES)
	_assign_ids(locations, old.get("locations", []), LOCATION_BASE, LOCATION_RANGES)

	var data := {
		game = GAME_NAME,
		version = DATA_VERSION,
		characters = characters,
		secret_characters = Globals.SECRET_CHARACTERS,
		difficulty_count = Globals.DIFFICULTY_COUNT,
		bosses = bosses,
		final_boss = Enemies.NOBODY,
		shadows = shadows,
		trap_candidates = TRAP_CANDIDATES,
		items = items,
		locations = locations,
	}
	var file := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[AP-Mod] cannot write %s (error %d)" % [OUT_PATH, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(data, "\t", false))
	file.close()
	print("[AP-Mod] wrote %d items, %d locations" % [items.size(), locations.size()])
	return true


static func _load_existing() -> Dictionary:
	if not FileAccess.file_exists(OUT_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(OUT_PATH))
	return parsed if parsed is Dictionary else {}


static func _assign_ids(entries: Array[Dictionary], old_entries: Array, base: int, ranges: Dictionary) -> void:
	var known := {}
	var used := {}
	var next_offset := {}
	for kind in ranges:
		next_offset[kind] = 0
	for old_entry in old_entries:
		var kind: String = old_entry.kind
		known["%s|%s" % [kind, old_entry.key]] = int(old_entry.id)
		used[int(old_entry.id)] = true
		next_offset[kind] = maxi(next_offset[kind], int(old_entry.id) - base - ranges[kind] + 1)

	for entry in entries:
		var kind: String = entry.kind
		var lookup := "%s|%s" % [kind, entry.key]
		if lookup in known:
			entry.id = known[lookup]
		else:
			assert(next_offset[kind] < RANGE_SIZE, "ID range full for %s" % kind)
			entry.id = base + ranges[kind] + next_offset[kind]
			next_offset[kind] += 1
		assert(not (entry.id in used and not (lookup in known)), "ID clash for %s" % lookup)
		used[entry.id] = true


static func _achievement_name(id: String) -> String:
	return NAME_OVERRIDES.get(id, _pretty(id))


static func _pretty(id: String) -> String:
	if id in PRETTY_OVERRIDES:
		return PRETTY_OVERRIDES[id]
	var words: PackedStringArray = []
	for word in id.split("_"):
		if word in ACRONYMS:
			words.append(ACRONYMS[word])
		else:
			words.append(word.capitalize())
	return " ".join(words)
