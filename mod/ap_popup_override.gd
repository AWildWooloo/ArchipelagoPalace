class_name APPopupOverride extends Node

const POPUP_SCRIPT := "res://source/ui/tooltip/unlock_popup.gd"
const ICON_DIR := "res://mods/archipelago/"
const WAIT_SECONDS := 2.0

var bridge: APBridge
var sent: Dictionary = {}
var sent_order: Array = []
var shown: Dictionary = {}
var loc_by_id: Dictionary = {}

var _batch_ref: Array = []
var _batch_index := 0
var _icon_cache: Dictionary = {}


func _init(p_bridge: APBridge) -> void:
	bridge = p_bridge


const MAX_PENDING_NOTES := 8
const BACKLOG_GRACE_MS := 4000

var pending_notes: Array = []
var _connected_msec := 0


func _ready() -> void:
	for loc in bridge.data.get("locations", []):
		loc_by_id[int(loc.id)] = loc
	APClient.node.printjson.connect(_on_printjson)
	APClient.node.connected.connect(_on_ap_connected)
	APClient.node.disconnected.connect(_reset)
	get_tree().node_added.connect(_on_node_added)


func _on_ap_connected(conn, _json) -> void:
	_connected_msec = Time.get_ticks_msec()
	pending_notes.clear()
	if not conn.obtained_item.is_connected(_on_obtained_item):
		conn.obtained_item.connect(_on_obtained_item)


func _on_obtained_item(item) -> void:
	var mode := int(bridge.slot.get("item_notifications", 0))
	if mode == 0 or APClient.node.conn == null:
		return
	if Time.get_ticks_msec() - _connected_msec < BACKLOG_GRACE_MS:
		return
	if item.src_player_id == APClient.node.conn.player_id or pending_notes.size() >= MAX_PENDING_NOTES:
		return
	var entry = bridge.item_by_id.get(int(item.id))
	var item_name: String = entry.name if entry != null else str(APClient.node.conn.get_gamedata_for_player(item.dest_player_id).get_item_name(int(item.id)))
	pending_notes.append({
		item_id = int(item.id),
		item = item_name,
		sender = APClient.node.conn.get_player_name(item.src_player_id),
		flags = int(item.flags),
		mode = mode,
	})
	AchievementManager.queue_unlock_popup(Achievements.PEE_YOUR_PANTS)


func _reset() -> void:
	sent.clear()
	sent_order.clear()
	shown.clear()
	pending_notes.clear()


func _apply_note(popup: Control, note: Dictionary) -> void:
	popup.visible = false
	await get_tree().process_frame
	if not is_instance_valid(popup) or popup.title == null or popup.description == null:
		return
	if note.get("sent_note", false):
		popup.title.text = "Sent %s" % note.item
		Util.shrink_label_to_bounds(popup.title, 104.0, 8)
		popup.description.text = "to %s\nfor %s" % [_escape(note.player), _escape(note.location)]
		if not (bool(note.for_me) and _set_own_item_icon(popup, int(note.item_id))):
			_set_icon(popup, int(note.flags))
		popup.visible = true
		return
	popup.title.text = "Received %s" % note.item
	Util.shrink_label_to_bounds(popup.title, 104.0, 8)
	popup.description.text = "from %s" % _escape(note.sender)
	if not _set_own_item_icon(popup, int(note.item_id)):
		_set_icon(popup, int(note.flags))
	popup.visible = true


func _on_printjson(json: Dictionary, _plain: String) -> void:
	if json.get("type", "") != "ItemSend" or APClient.node.conn == null:
		return
	var item: Dictionary = json.get("item", {})
	if int(item.get("player", -1)) != APClient.node.conn.player_id:
		return
	var receiver := int(json.get("receiving", -1))
	var loc_id := int(item.get("location", -1))
	var item_name: String = str(APClient.node.conn.get_gamedata_for_player(receiver).get_item_name(int(item.get("item", 0))))
	sent[loc_id] = {
		item = item_name,
		player = APClient.node.conn.get_player_name(receiver),
		flags = int(item.get("flags", 0)),
		item_id = int(item.get("item", 0)),
		for_me = receiver == APClient.node.conn.player_id,
	}
	sent_order.append(loc_id)
	_queue_check_note(loc_id, sent[loc_id])


const NOTE_LOCATION_KINDS := ["spell_take", "boss", "shadow_met", "shadow_beaten"]


func _queue_check_note(loc_id: int, info: Dictionary) -> void:
	if not bridge.active or pending_notes.size() >= MAX_PENDING_NOTES:
		return
	var loc: Dictionary = loc_by_id.get(loc_id, {})
	if not (loc.get("kind", "") in NOTE_LOCATION_KINDS):
		return
	if Time.get_ticks_msec() - _connected_msec < BACKLOG_GRACE_MS:
		return
	pending_notes.append({
		item_id = int(info.item_id),
		item = info.item,
		flags = int(info.flags),
		player = info.player,
		location = loc.get("name", ""),
		for_me = bool(info.for_me),
		sent_note = true,
	})
	AchievementManager.queue_unlock_popup(Achievements.PEE_YOUR_PANTS)


func _on_node_added(node: Node) -> void:
	if not bridge.active or not node is Control:
		return
	var script: Script = node.get_script()
	if script == null or script.resource_path != POPUP_SCRIPT:
		return
	var queue: Array = AchievementManager.unlock_popup_queue
	if not is_same(queue, _batch_ref):
		_batch_ref = queue
		_batch_index = 0
	if _batch_index >= queue.size():
		return
	var achievement: String = str(queue[_batch_index])
	_batch_index += 1
	if achievement == Achievements.PEE_YOUR_PANTS and not pending_notes.is_empty():
		_apply_note(node, pending_notes.pop_front())
		return
	_apply(node, achievement)


func _location_for(achievement: String) -> int:
	var key := ""
	if achievement in Achievements.SPELL:
		key = "spell_unlock|%s" % achievement
	elif achievement in Achievements.SINGLE_ACHIEVEMENTS:
		key = "achievement|%s" % achievement
	if key != "":
		return int(bridge.loc_ids.get(key, -1))
	var character = Achievements.CHARACTER_DIFFICULTY.find_key(achievement)
	if character != null:
		for i in range(sent_order.size() - 1, -1, -1):
			var loc: Dictionary = loc_by_id.get(sent_order[i], {})
			if loc.get("kind", "") == "char_win" and loc.get("character", "") == character and not shown.has(sent_order[i]):
				return sent_order[i]
	return -1


func _apply(popup: Control, achievement: String) -> void:
	if achievement == "jo_permit" and bool(bridge.slot.get("disable_slur_check", false)):
		_apply_slur_notice(popup)
		return
	var loc_id := _location_for(achievement)
	if loc_id < 0 or shown.has(loc_id):
		return
	popup.visible = false
	await _rewrite(popup, loc_id)
	if is_instance_valid(popup):
		popup.visible = true


func _apply_slur_notice(popup: Control) -> void:
	popup.visible = false
	await get_tree().process_frame
	if not is_instance_valid(popup) or popup.title == null or popup.description == null:
		return
	popup.title.text = "Slur submitted"
	Util.shrink_label_to_bounds(popup.title, 104.0, 8)
	popup.description.text = "That check is disabled,\nso nothing was sent"
	_set_icon(popup, 0)
	popup.visible = true


func _rewrite(popup: Control, loc_id: int) -> void:
	await get_tree().process_frame
	if not is_instance_valid(popup) or popup.title == null or popup.description == null:
		return
	var waited := 0.0
	while not sent.has(loc_id) and waited < WAIT_SECONDS:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
		if not is_instance_valid(popup):
			return
	if not sent.has(loc_id) or not is_instance_valid(popup):
		return
	shown[loc_id] = true
	var info: Dictionary = sent[loc_id]
	var location_name: String = loc_by_id.get(loc_id, {}).get("name", "")
	popup.title.text = "Sent %s" % info.item
	Util.shrink_label_to_bounds(popup.title, 104.0, 8)
	popup.description.text = "to %s\nfor %s" % [_escape(info.player), _escape(location_name)]
	if not (bool(info.get("for_me", false)) and _set_own_item_icon(popup, int(info.get("item_id", 0)))):
		_set_icon(popup, int(info.flags))


func _set_own_item_icon(popup: Control, item_id: int) -> bool:
	var entry = bridge.item_by_id.get(item_id)
	if entry == null:
		return false
	var icon = popup.icon
	if entry.kind in ["spell", "base_spell", "special_spell", "standard_spell"]:
		var spell = Spell._instantiate_spell(str(entry.key))
		if spell == null:
			return false
		icon.character_icon.visible = false
		icon.icon.visible = false
		icon.spell_sprite.link_spell(spell)
		icon.spell_sprite.visible = true
		return true
	if entry.kind == "character":
		icon.spell_sprite.visible = false
		icon.icon.visible = false
		icon.character_icon.set_character(str(entry.key), false)
		icon.character_icon.visible = true
		return true
	return false


func _set_icon(popup: Control, flags: int) -> void:
	var texture := _icon_for(flags)
	if texture == null:
		return
	var icon = popup.icon
	icon.character_icon.visible = false
	icon.spell_sprite.visible = false
	icon.icon.visible = true
	icon.icon.texture = texture


func _icon_for(flags: int) -> Texture2D:
	var kind := "progression" if flags & 1 else ("useful" if flags & 2 else ("trap" if flags & 4 else "filler"))
	for path in [ICON_DIR + "ap_icon_%s.png" % kind, ICON_DIR + "ap_icon.png"]:
		if _icon_cache.has(path):
			if _icon_cache[path] != null:
				return _icon_cache[path]
		else:
			_icon_cache[path] = load(path) if ResourceLoader.exists(path) else null
			if _icon_cache[path] != null:
				return _icon_cache[path]
	return null


func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
