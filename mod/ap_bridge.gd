class_name APBridge extends Node

const DATA_PATH := "res://mods/archipelago/ap_data.json"

var data: Dictionary = {}
var item_by_id: Dictionary = {}
var loc_ids: Dictionary = {}
var ap_spells: Dictionary = {}
var base_spell_keys: Dictionary = {}
var special_spell_keys: Dictionary = {}
var standard_spell_keys: Dictionary = {}
var tile_keys: Dictionary = {}
var received_tiles: Dictionary = {}
var character_achievement: Dictionary = {}
var received_characters: Dictionary = {}
var _sync_polls := 0
var shadow_to_base: Dictionary = {}
var char_by_difficulty_ach: Dictionary = {}

const MIN_POOL := 2

var _empty_select_polls := 0
var _select_faded := false
var _skip_hidden := false
var _hidden_panels: Array = []
var _select_open := false
var _select_offered: Array = []

var active := false
var slot: Dictionary = {}
var received_spells: Dictionary = {}
var best_win: Dictionary = {}
var any_win := false
var goal_sent := false

var _hooked_enemy = null
var _hooked_select: Node = null
var _poll := 0.0


func _ready() -> void:
	_load_data()
	APClient.node.connected.connect(_on_connected)
	APClient.node.disconnected.connect(_on_disconnected)
	AchievementManager.unlocked_achievement.connect(_on_unlocked_achievement)
	get_tree().node_added.connect(_on_tree_node_added)


func _load_data() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("[AP-Mod] could not read %s" % DATA_PATH)
		return
	data = parsed
	var has_lexicographer := false
	for entry in data.items:
		if entry.kind == "character" and entry.key == "lexicographer":
			has_lexicographer = true
	if not has_lexicographer:
		data.items.append({id = 7700706, kind = "character", key = "lexicographer",
				name = "Lexicographer (Character)", achievement = ""})
	for item in data.items:
		item_by_id[int(item.id)] = item
		if item.kind == "spell":
			ap_spells[item.key] = true
		elif item.kind == "base_spell":
			base_spell_keys[item.key] = true
		elif item.kind == "special_spell":
			special_spell_keys[item.key] = true
		elif item.kind == "standard_spell":
			standard_spell_keys[item.key] = true
		elif item.kind == "tile":
			tile_keys[item.key] = true
		elif item.kind == "character":
			character_achievement[item.key] = item.achievement
	for loc in data.locations:
		loc_ids["%s|%s" % [loc.kind, loc.key]] = int(loc.id)
	for base in data.shadows:
		shadow_to_base[data.shadows[base]] = base
	for character in Achievements.CHARACTER_DIFFICULTY:
		char_by_difficulty_ach[Achievements.CHARACTER_DIFFICULTY[character]] = character


func _on_connected(conn, _json) -> void:
	slot = conn.slot_data
	active = true
	goal_sent = false
	received_spells.clear()
	received_tiles.clear()
	received_characters.clear()
	best_win.clear()
	any_win = false
	if not conn.obtained_item.is_connected(_on_item):
		conn.obtained_item.connect(_on_item)
	if not conn.refresh_items.is_connected(_on_refresh_items):
		conn.refresh_items.connect(_on_refresh_items)
	for item in conn.received_items:
		_on_item(item)
	_sync_clearances()
	_sync_from_save()
	_sync_characters()
	_hook_existing_character_selects()
	_check_goal()
	print("[AP-Mod] bridge active: %d spells received so far" % received_spells.size())


func _on_disconnected() -> void:
	active = false
	received_spells.clear()
	_unhook_enemy()


func _on_item(item) -> void:
	var entry = item_by_id.get(int(item.id))
	if entry != null and entry.kind in ["spell", "base_spell", "special_spell", "standard_spell"]:
		received_spells[entry.key] = true
		print("[AP-Mod] spell received: %s (%s)" % [entry.key, entry.kind])
		_add_to_live_pool(entry.key)
	elif entry != null and entry.kind == "tile":
		received_tiles[entry.key] = true
	elif entry != null and entry.kind == "character":
		received_characters[entry.key] = true
		print("[AP-Mod] character received: %s" % entry.key)
		_sync_characters()


func _on_refresh_items(items) -> void:
	received_spells.clear()
	received_tiles.clear()
	received_characters.clear()
	for item in items:
		_on_item(item)


func _gated_characters() -> Array:
	return slot.get("gated_characters", [])


func _locked_character_for(achievement: String) -> String:
	for character in _gated_characters():
		if character_achievement.get(character, "") == achievement and not character in received_characters:
			return character
	return ""


func _relock_character(achievement: String, first: bool) -> void:
	if not _enter("relock_character"):
		return
	_relock_character_impl(achievement, first)
	_leave("relock_character")


func _relock_character_impl(achievement: String, first: bool) -> void:
	if not SaveManager.has_valid_selected_save():
		return
	SaveManager.get_save().set_achievement_level(achievement, 0)
	SaveManager.store_selected_save()
	if not first:
		AchievementManager.unlock_popup_queue.erase(achievement)
	print("[AP-Mod] character stays locked until received: %s" % achievement)


func _sync_characters() -> void:
	if not _enter("sync_characters"):
		return
	_sync_characters_impl()
	_leave("sync_characters")


func _sync_characters_impl() -> void:
	if not active or not SaveManager.has_valid_selected_save():
		return
	var save = SaveManager.get_save()
	var changed := false
	for character in _gated_characters():
		var achievement: String = character_achievement.get(character, "")
		if achievement == "":
			continue
		var unlocked: bool = save.get_achievement_level(achievement) >= 1
		var received: bool = character in received_characters
		if received and not unlocked:
			save.set_achievement_level(achievement, 1)
			changed = true
			print("[AP-Mod] character unlocked: %s" % character)
		elif not received and unlocked:
			save.set_achievement_level(achievement, 0)
			changed = true
			print("[AP-Mod] character locked until received: %s" % character)
	var start := _start_character()
	if start != "lexicographer":
		var start_achievement: String = character_achievement.get(start, "")
		if start_achievement != "" and save.get_achievement_level(start_achievement) < 1:
			save.set_achievement_level(start_achievement, 1)
			changed = true
			print("[AP-Mod] starting character unlocked: %s" % start)
	if changed:
		SaveManager.store_selected_save()
	_select_playable_character()


func _opens_clearances() -> bool:
	var levels: Array = slot.get("clearance_levels", [])
	if levels.is_empty():
		return false
	levels = levels.duplicate()
	levels.sort()
	for i in levels.size():
		if int(levels[i]) != i:
			return true
	return false


func _sync_clearances() -> void:
	if not _opens_clearances():
		return
	if not active or not SaveManager.has_valid_selected_save():
		return
	var levels: Array = slot.get("clearance_levels", [])
	if levels.is_empty():
		return
	levels = levels.duplicate()
	levels.sort()
	var included: Array = slot.get("included_characters", [])
	var save = SaveManager.get_save()
	var changed := false
	for character in Achievements.CHARACTER_DIFFICULTY:
		if not included.is_empty() and not character in included:
			continue
		var achievement: String = Achievements.CHARACTER_DIFFICULTY[character]
		var level: int = save.get_achievement_level(achievement)
		var target: int = maxi(level, int(levels[0]))
		for i in range(levels.size() - 1):
			if target >= int(levels[i]) + 1:
				target = maxi(target, int(levels[i + 1]))
		if target > level:
			save.set_achievement_level(achievement, target)
			changed = true
			print("[AP-Mod] clearance opened for %s: up to clearance %d" % [character, target])
	if changed:
		SaveManager.store_selected_save()


const CHARACTER_SELECT_SCRIPT := "res://source/ui/menu/character_select/character_select.gd"


const STATE_CFG_PATH := "user://archipelago_connection.cfg"


func _start_character() -> String:
	return str(slot.get("start_character", "lexicographer"))


func _lexicographer_achievement() -> String:
	return str(slot.get("lexicographer_unlock", ""))


func _state_key() -> String:
	var save_name: Variant = SaveManager.get_selected_save_name()
	return str(save_name) if save_name != null else ""


func _lexicographer_unlocked() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(STATE_CFG_PATH) != OK:
		return false
	return bool(cfg.get_value("lexicographer", _state_key(), false))


func _set_lexicographer_unlocked() -> void:
	if _lexicographer_unlocked():
		return
	var cfg := ConfigFile.new()
	cfg.load(STATE_CFG_PATH)
	cfg.set_value("lexicographer", _state_key(), true)
	cfg.save(STATE_CFG_PATH)
	print("[AP-Mod] Lexicographer unlocked (by %s)" % _lexicographer_achievement())


func _is_granted_unlock(achievement: String) -> bool:
	if not active:
		return false
	if achievement == _lexicographer_achievement():
		return true
	for character in character_achievement:
		if character_achievement[character] == achievement:
			return character == _start_character() or character in received_characters
	return false


func _is_ap_locked(character: String) -> bool:
	if not active:
		return false
	if character == "lexicographer" and _lexicographer_achievement() != "":
		return not _lexicographer_unlocked()
	return character in _gated_characters() and not character in received_characters


func _on_tree_node_added(node: Node) -> void:
	var script: Script = node.get_script()
	if script == null or script.resource_path != CHARACTER_SELECT_SCRIPT:
		return
	await get_tree().process_frame
	_hook_character_select(node)


func _hook_character_select(node: Node) -> void:
	if not is_instance_valid(node) or node.has_meta("ap_hooked") or node.character_selector == null:
		return
	node.set_meta("ap_hooked", true)
	_hooked_select = node
	node.character_selector.selected.connect(_on_character_selected.bind(node))
	print("[AP-Mod] character select hooked")


func _apply_locked_icons() -> void:
	if not is_instance_valid(_hooked_select) or _hooked_select.character_selector == null:
		return
	for icon in _hooked_select.character_selector.icons:
		if not is_instance_valid(icon) or not icon.has_node("%CharacterIcon"):
			continue
		var portrait: Node = icon.get_node("%CharacterIcon")
		if _is_ap_locked(str(icon.character)):
			portrait.modulate = Color.BLACK
		elif str(icon.character) == "lexicographer":
			portrait.modulate = Color.WHITE


func _hook_existing_character_selects() -> void:
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var script: Script = node.get_script()
		if script != null and script.resource_path == CHARACTER_SELECT_SCRIPT:
			_hook_character_select(node)
			return
		stack.append_array(node.get_children())


func _on_character_selected(select_node) -> void:
	_apply_locked_icons()
	var selector = select_node.character_selector
	if not _is_ap_locked(str(selector.selected_character)):
		return
	selector.selected_is_unlocked = false
	selector.prep_character_sprite(Globals.is_character_trans(selector.selected_character, selector.get_character_difficulty(selector.selected_character)))
	var unknown: String = StringManager.get_string("menu/character_select/unknown")
	selector.get_node("%TitleLabel").text = StringManager.get_string("menu/character_select/locked")
	selector.get_node("%DescriptionLabel").text = "Locked until the multiworld sends this character."
	for label in ["%NameLabel", "%SexLabel", "%HeightLabel", "%WeightLabel", "%OccupationLabel", "%SpellName", "%SpellDescription", "%InfoTitle", "%InfoLabel"]:
		selector.get_node(label).text = unknown
	selector.get_node("%SpellSprite").modulate = Color.BLACK
	selector.get_node("%InfoSprite").modulate = Color.BLACK
	select_node.start_button.set_disabled(true)


func _select_playable_character() -> void:
	if not SaveManager.has_valid_selected_save():
		return
	var save_data = SaveManager.get_save_data()
	if not _is_ap_locked(str(save_data.selected_character)):
		return
	var pick := ""
	if not _is_ap_locked(_start_character()):
		pick = _start_character()
	else:
		for character in received_characters:
			if not _is_ap_locked(character):
				pick = character
				break
	if pick == "":
		return
	save_data.selected_character = pick
	print("[AP-Mod] selected character is locked; switched to %s" % pick)


func _add_to_live_pool(spell: String, allow_held: bool = false, reason: String = "added %s to the running spell pool") -> void:
	var main = Game.main
	if not is_instance_valid(main) or not "spell_pool" in main:
		return
	if spell in main.spell_pool or not Globals.SPELL_POOL.has(spell):
		return
	if not allow_held and is_instance_valid(Game.player) and Game.player.has_spell_id(spell):
		return
	main.spell_pool[spell] = _earned_weight(Globals.SPELL_POOL[spell])
	print("[AP-Mod] " + reason % spell)


func _track_select() -> void:
	var main = Game.main
	var select = null
	if is_instance_valid(main) and "spell_select" in main and is_instance_valid(main.spell_select):
		select = main.spell_select
	var open: bool = select != null and select.select_started and not select.select_completed
	if open:
		_select_open = true
		_select_offered.clear()
		for panel in select.get_spells():
			if panel.spell != null:
				_select_offered.append(str(panel.spell.id))
			_hook_select_panel(panel)
		return
	if not _select_open:
		return
	_select_open = false
	var offered: Array = _select_offered.duplicate()
	_select_offered.clear()
	await get_tree().create_timer(1.0).timeout
	for spell in offered:
		if spell in received_spells:
			_add_to_live_pool(spell, duplicates_allowed(), "returned %s to the running spell pool")


func _hook_select_panel(panel) -> void:
	if panel.has_meta("ap_take_hooked"):
		return
	panel.set_meta("ap_take_hooked", true)
	panel.selected.connect(_on_select_panel_selected.bind(panel))


func _on_select_panel_selected(panel) -> void:
	if not active or not is_instance_valid(panel) or panel.spell == null:
		return
	var spell_id := str(panel.spell.id)
	if spell_id in ap_spells and spell_id in received_spells:
		_send("spell_take", spell_id)


func duplicates_allowed() -> bool:
	return bool(slot.get("allow_duplicates", false))


func _keep_held_spells_in_pool() -> void:
	if not duplicates_allowed() or not is_instance_valid(Game.player):
		return
	for spell in Game.player.get_spells():
		if spell.secret_id == "" and spell.id in received_spells:
			_add_to_live_pool(spell.id, true, "kept %s in the running spell pool (duplicates allowed)")


func _is_held(spell: String) -> bool:
	return is_instance_valid(Game.player) and Game.player.has_spell_id(spell)


func _earned_weight(weight: float) -> float:
	return weight if weight > 0.0 else 1.0


func _is_unearned(spell_id: String) -> bool:
	if spell_id == "fingernail":
		return true
	return _is_gated(spell_id) and not spell_id in received_spells


func _hide_unearned_select() -> void:
	var main = Game.main
	var select = null
	if is_instance_valid(main) and "spell_select" in main and is_instance_valid(main.spell_select):
		select = main.spell_select
	if select == null or not select.select_started or select.select_completed:
		return
	var panels: Array = select.get_spells()
	_update_new_markers(select)
	var unearned: Array = []
	for panel in panels:
		if panel.spell != null and _is_unearned(str(panel.spell.id)):
			unearned.append(panel)
	if unearned.is_empty():
		_restore_select(select)
		return
	if unearned.size() == panels.size():
		select.modulate.a = 0.0
		_select_faded = true
		for panel in panels:
			if panel.visible:
				panel.visible = false
				panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if not panel in _hidden_panels:
					_hidden_panels.append(panel)
		var skip = select.skip_button
		if is_instance_valid(skip) and skip.visible:
			skip.visible = false
			_skip_hidden = true
		return
	if _select_faded:
		select.modulate.a = 1.0
		_select_faded = false
	for panel in _hidden_panels.duplicate():
		if is_instance_valid(panel) and not panel in unearned:
			panel.forced_hidden = false
			panel.visible = true
			panel.mouse_filter = Control.MOUSE_FILTER_STOP
			_hidden_panels.erase(panel)
	for panel in unearned:
		panel.forced_hidden = true
		if panel.visible:
			panel.visible = false
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not panel in _hidden_panels:
				_hidden_panels.append(panel)
				print("[AP-Mod] hid unearned spell from the select: %s" % str(panel.spell.id))


const NEW_MARKER_NAME := "APNewMarker"
const NEW_MARKER_POSITION := Vector2(6, 80)
const NEW_MARKER_SCALE := Vector2(0.5, 0.5)
var _marker_texture: Texture2D = null


func _spell_take_unsent(spell_id: String) -> bool:
	var id: int = loc_ids.get("spell_take|%s" % spell_id, -1)
	return id >= 0 and APClient.node.location_exists(id) and not APClient.node.location_checked(id)


func _update_new_markers(select) -> void:
	for panel in select.get_spells():
		var holder: Node = panel.panel
		if holder == null:
			continue
		var marker: Sprite2D = holder.get_node_or_null(NEW_MARKER_NAME)
		var show: bool = panel.spell != null and not panel.is_censored and _spell_take_unsent(str(panel.spell.id))
		if marker == null:
			if not show:
				continue
			if _marker_texture == null and ResourceLoader.exists("res://mods/archipelago/ap_icon.png"):
				_marker_texture = load("res://mods/archipelago/ap_icon.png")
			if _marker_texture == null:
				return
			marker = Sprite2D.new()
			marker.name = NEW_MARKER_NAME
			marker.texture = _marker_texture
			marker.centered = false
			marker.position = NEW_MARKER_POSITION
			marker.scale = NEW_MARKER_SCALE
			holder.add_child(marker)
		marker.visible = show


func _restore_select(select) -> void:
	if _select_faded and is_instance_valid(select):
		select.modulate.a = 1.0
	_select_faded = false
	if _skip_hidden and is_instance_valid(select) and is_instance_valid(select.skip_button):
		select.skip_button.visible = true
	_skip_hidden = false
	for panel in _hidden_panels:
		if is_instance_valid(panel):
			panel.forced_hidden = false
			panel.visible = true
			panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_hidden_panels.clear()


func _auto_skip_empty_select() -> void:
	var main = Game.main
	if not is_instance_valid(main) or not "spell_select" in main or not is_instance_valid(main.spell_select):
		_empty_select_polls = 0
		return
	var select = main.spell_select
	if not select.select_started or select.select_completed:
		_empty_select_polls = 0
		return
	var panels: Array = select.get_spells()
	var unearned: Array = []
	for panel in panels:
		if panel.spell != null and _is_unearned(str(panel.spell.id)):
			unearned.append(panel)
	if unearned.is_empty():
		_empty_select_polls = 0
		return
	_empty_select_polls += 1
	if _empty_select_polls < 4:
		return
	_empty_select_polls = 0
	if unearned.size() == panels.size():
		print("[AP-Mod] spell select skipped: nothing unlocked to offer")
		select._on_skip_button_pressed()
		return


func modify_spell_pool(pool: Dictionary, _category = "", base_pool: Dictionary = {}) -> void:
	if not _gating():
		return
	var candidates := {}
	for spell in pool.keys():
		candidates[spell] = true
	for spell in ap_spells:
		candidates[spell] = true
	var drop: Array = []
	for spell in candidates:
		if _is_excluded(spell):
			if spell in base_pool:
				pool[spell] = base_pool[spell]
		elif _is_gated(spell):
			if spell in received_spells:
				if spell in base_pool:
					pool[spell] = _earned_weight(base_pool[spell])
			elif spell in pool:
				drop.append(spell)
	var remaining: int = 0
	for spell in pool:
		if not spell in drop and not _is_held(spell):
			remaining += 1
	if remaining < MIN_POOL:
		drop.sort_custom(func(a, b): return pool[a] < pool[b])
		var kept: Array = []
		while remaining < MIN_POOL and not drop.is_empty():
			var placeholder = drop.pop_front()
			kept.append(placeholder)
			pool[placeholder] = 0.001
			remaining += 1
		push_warning("[AP-Mod] too few spells unlocked for a spell select; keeping placeholders: %s" % str(kept))
		print("[AP-Mod] placeholders kept so the spell select cannot hang: %s" % str(kept))
	for spell in drop:
		pool.erase(spell)
	print("[AP-Mod] spell pool filtered (%s): %d withheld, %d left in pool" % [str(_category), drop.size(), pool.size()])
	if pool.size() <= 15:
		print("[AP-Mod]   left in pool: %s" % str(pool.keys()))


func filter_query_pool(query, pool: Dictionary) -> void:
	_filter_query_pool_impl(query, pool)
	if _gating_quiet():
		_add_earned_to_query_pool(query, pool)
		_top_up_query_pool(query, pool)


func _add_earned_to_query_pool(query, pool: Dictionary) -> void:
	if str(query.id) != "spell_select":
		return
	if not query.forced_spells.is_empty() or not query.must_allow_curses.is_empty() or not query.must_allow_any_curse.is_empty():
		return
	var added: Array = []
	for spell in received_spells:
		if spell in pool or spell in query.exclude_spells or not Globals.SPELL_POOL.has(spell):
			continue
		if not query.include_spells.is_empty() and not spell in query.include_spells:
			continue
		if _is_held(spell) and not duplicates_allowed():
			continue
		pool[spell] = _earned_weight(float(Globals.SPELL_POOL[spell]))
		added.append(spell)
	if not added.is_empty():
		print("[AP-Mod] added earned spells to the spell select pick: %s" % str(added))


func _top_up_query_pool(query, pool: Dictionary) -> void:
	var usable := 0
	for spell in pool:
		var held_and_blocked: bool = _is_held(spell) and not (duplicates_allowed() and spell in received_spells)
		if not held_and_blocked and float(pool[spell]) > 0.0:
			usable += 1
	if usable >= MIN_POOL:
		return
	var candidates: Array = []
	for spell in Globals.SPELL_POOL:
		if spell in pool or _is_held(spell) or float(Globals.SPELL_POOL[spell]) <= 0.0:
			continue
		if not _is_unearned(spell):
			continue
		candidates.append(spell)
	candidates.sort_custom(func(a, b): return Globals.SPELL_POOL[a] < Globals.SPELL_POOL[b])
	var added: Array = []
	while usable < MIN_POOL and not candidates.is_empty():
		var spell = candidates.pop_front()
		pool[spell] = float(Globals.SPELL_POOL[spell])
		added.append(spell)
		usable += 1
	for spell in pool:
		if float(pool[spell]) <= 0.0 and not _is_held(spell):
			pool[spell] = 0.001
	print("[AP-Mod] query '%s' topped up with placeholders: %s" % [str(query.id), str(added)])


func _gating_quiet() -> bool:
	if not active:
		return false
	var main = Game.main
	return not (is_instance_valid(main) and main.tutorial != null and main.tutorial.active)


func _filter_query_pool_impl(query, pool: Dictionary) -> void:
	if not _gating():
		return
	var keep: Array = []
	var drop: Array = []
	for spell in pool.keys():
		if _is_gated(spell) and not spell in received_spells:
			drop.append(spell)
		else:
			keep.append(spell)
	if drop.is_empty():
		return
	var usable := 0
	for spell in keep:
		var blocked: bool = _is_held(spell) and not (duplicates_allowed() and spell in received_spells)
		if not blocked and float(pool[spell]) > 0.0:
			usable += 1
	if usable < MIN_POOL:
		if keep.is_empty() and pool.size() < MIN_POOL:
			return
		drop.sort_custom(func(a, b): return pool[a] < pool[b])
		while usable < MIN_POOL and not drop.is_empty():
			var kept_spell = drop.pop_front()
			keep.append(kept_spell)
			pool[kept_spell] = 0.001
			if not _is_held(kept_spell):
				usable += 1
		print("[AP-Mod] placeholders kept in query '%s': %s" % [str(query.id), str(keep)])
	for spell in drop:
		pool.erase(spell)
	print("[AP-Mod] spell query '%s': withheld %s" % [str(query.id), str(drop)])


func _gating() -> bool:
	if not active:
		print("[AP-Mod] spell gate skipped: not connected")
		return false
	var main = Game.main
	if is_instance_valid(main) and main.tutorial != null and main.tutorial.active:
		print("[AP-Mod] spell gate skipped: tutorial is active")
		return false
	return true


func _is_gated(spell: String) -> bool:
	if _is_excluded(spell):
		return false
	if spell in ap_spells:
		return true
	if spell in base_spell_keys:
		return bool(slot.get("base_spells", false))
	if spell in special_spell_keys:
		return bool(slot.get("special_spells", false))
	if spell in standard_spell_keys:
		return bool(slot.get("standard_spells", false))
	return false


func _is_excluded(spell: String) -> bool:
	return spell in slot.get("excluded_spells", [])


func filter_starting_spells(player) -> void:
	if not active or not slot.get("base_spells", false):
		return
	var main = Game.main
	if is_instance_valid(main) and main.tutorial.active:
		return
	for spell in player.starting_spells.duplicate():
		if spell in base_spell_keys and not spell in received_spells and not _is_excluded(spell):
			player.starting_spells.erase(spell)
			print("[AP-Mod] starting spell withheld until received: ", spell)


func _send(kind: String, key: String) -> void:
	var id: int = loc_ids.get("%s|%s" % [kind, key], -1)
	if id < 0 or not APClient.node.location_exists(id) or APClient.node.location_checked(id):
		return
	APClient.node.collect_location(id)
	print("[AP-Mod] check sent: %s %s" % [kind, key])


var _depth: Dictionary = {}


func _enter(fn: String) -> bool:
	_depth[fn] = int(_depth.get(fn, 0)) + 1
	if _depth[fn] > 6:
		var report := "[AP-Mod] RECURSION in %s: %s" % [fn, str(get_stack())]
		print(report)
		push_error(report)
		_depth[fn] = int(_depth[fn]) - 1
		return false
	return true


func _leave(fn: String) -> void:
	_depth[fn] = int(_depth.get(fn, 1)) - 1


func _on_unlocked_achievement(achievement: String, count: int, store: bool) -> void:
	if not _enter("unlocked_achievement"):
		return
	_on_unlocked_achievement_impl(achievement, count, store)
	_leave("unlocked_achievement")


func _on_unlocked_achievement_impl(achievement: String, count: int, _store: bool) -> void:
	if not active:
		return
	if _lexicographer_achievement() != "" and achievement == _lexicographer_achievement():
		_set_lexicographer_unlocked()
	var locked_character := _locked_character_for(achievement)
	if locked_character != "":
		var loc_id: int = loc_ids.get("achievement|%s" % achievement, -1)
		var first: bool = loc_id >= 0 and not APClient.node.location_checked(loc_id)
		_relock_character.call_deferred(achievement, first)
	if achievement in Achievements.SPELL:
		_send("spell_unlock", achievement)
	elif achievement in char_by_difficulty_ach:
		_record_win(char_by_difficulty_ach[achievement], count)
	elif achievement == Achievements.OVERALL_MAX_DIFFICULTY:
		any_win = true
		_check_goal()
	elif achievement in Achievements.SINGLE_ACHIEVEMENTS:
		if count >= Achievements.COUNTS.get(achievement, 1):
			_send("achievement", achievement)


func _record_win(character: String, count: int) -> void:
	for difficulty in count:
		_send("char_win", "%s:%d" % [character, difficulty])
	best_win[character] = maxi(best_win.get(character, -1), count - 1)
	any_win = true
	_check_goal()


func _sync_from_save() -> void:
	if not SaveManager.has_valid_selected_save():
		return
	var save = SaveManager.get_save()
	for loc in data.locations:
		match loc.kind:
			"achievement", "spell_unlock":
				if _is_granted_unlock(loc.key):
					continue
				if save.get_achievement_level(loc.key) >= Achievements.COUNTS.get(loc.key, 1):
					_send(loc.kind, loc.key)
	if _opens_clearances():
		return
	for character in Achievements.CHARACTER_DIFFICULTY:
		var level: int = save.get_achievement_level(Achievements.CHARACTER_DIFFICULTY[character])
		if level > 0:
			_record_win(character, level)


func _drop_stale_omelas_listener() -> void:
	if is_instance_valid(Game.main):
		return
	for connection in get_tree().node_added.get_connections():
		var callable: Callable = connection.callable
		if callable.get_method() == &"_omelas_shader_on_node_added":
			get_tree().node_added.disconnect(callable)
			print("[AP-Mod] dropped a stale final-boss shader listener")


func _process(delta: float) -> void:
	_drop_stale_omelas_listener()
	if not active:
		return
	_hide_unearned_select()
	_poll += delta
	if _poll < 0.4:
		return
	_poll = 0.0
	_sync_polls += 1
	if _sync_polls >= 5:
		_sync_polls = 0
		_sync_characters()
		_sync_clearances()
	_apply_locked_icons()
	_poll_spells()
	_poll_enemy()
	_track_select()
	_keep_held_spells_in_pool()
	_auto_skip_empty_select()


func _poll_spells() -> void:
	var player = Game.player
	if not is_instance_valid(player):
		return
	for spell in player.get_spells():
		if spell.secret_id == "" and spell.id in ap_spells:
			_send("spell_take", spell.id)


func _poll_enemy() -> void:
	var enemy = Game.enemy
	if enemy == _hooked_enemy:
		return
	_unhook_enemy()
	if not is_instance_valid(enemy):
		return
	_hooked_enemy = enemy
	var id: String = str(enemy.id)
	if id in shadow_to_base:
		_send("shadow_met", shadow_to_base[id])
	enemy.started_dying.connect(_on_enemy_dying.bind(id))


func _unhook_enemy() -> void:
	_hooked_enemy = null


func _on_enemy_dying(id: String) -> void:
	if not active:
		return
	if id in shadow_to_base:
		_send("shadow_beaten", shadow_to_base[id])
	if id in data.bosses:
		_send("boss", id)


func _check_goal() -> void:
	if goal_sent or not active:
		return
	var characters: Array = []
	for character in data.characters:
		if character in data.secret_characters and not slot.get("include_ex", false):
			continue
		var included: Array = slot.get("included_characters", [])
		if not included.is_empty() and not character in included:
			continue
		characters.append(character)
	var done := false
	match int(slot.get("goal", 0)):
		0:
			done = any_win
		1:
			done = _characters_won_at(characters, 0) >= int(slot.get("goal_character_count", 1))
		2:
			done = _characters_won_at(characters, int(slot.get("goal_difficulty", 0))) >= int(slot.get("goal_character_count", 1))
	if done:
		goal_sent = true
		APClient.node.set_client_status(APClient.node.ClientStatus.CLIENT_GOAL)
		print("[AP-Mod] goal complete!")


func _characters_won_at(characters: Array, difficulty: int) -> int:
	var count := 0
	for character in characters:
		if best_win.get(character, -1) >= difficulty:
			count += 1
	return count
