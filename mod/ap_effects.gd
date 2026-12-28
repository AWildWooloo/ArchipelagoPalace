class_name APEffects extends Node

const CFG_PATH := "user://archipelago_connection.cfg"
const HEAL_AMOUNT := 3
const MAX_PENDING_HEALS := 5
const TILES_PER_TRAP := 2

var bridge: APBridge
var key := ""
var processed := 0
var pending_traps: Array = []
var pending_heals := 0


func _init(p_bridge: APBridge) -> void:
	bridge = p_bridge


func _ready() -> void:
	APClient.node.connected.connect(_on_connected)
	APClient.node.disconnected.connect(_on_disconnected)


static func traps_enabled() -> bool:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	return bool(cfg.get_value("options", "apply_traps", true))


static func set_traps_enabled(value: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value("options", "apply_traps", value)
	cfg.save(CFG_PATH)


func _on_connected(conn, _json) -> void:
	key = "%s|%s" % [APClient.node.creds.slot, conn.seed_name]
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	processed = int(cfg.get_value("effects", "processed|" + key, 0))
	pending_traps = cfg.get_value("effects", "traps|" + key, [])
	pending_heals = int(cfg.get_value("effects", "heals|" + key, 0))
	if not conn.obtained_item.is_connected(_on_obtained):
		conn.obtained_item.connect(_on_obtained)
	for i in conn.received_items.size():
		_handle(conn.received_items[i], i)


func _on_disconnected() -> void:
	key = ""


func _on_obtained(item) -> void:
	var index: int = APClient.node.conn.received_items.find(item)
	if index < 0:
		index = processed
	_handle(item, index)


func _handle(item, index: int) -> void:
	if index < processed:
		return
	processed = index + 1
	var entry = bridge.item_by_id.get(int(item.id))
	if entry != null:
		if entry.kind == "trap":
			pending_traps.append(entry.key)
		elif entry.kind == "filler":
			pending_heals = mini(pending_heals + 1, MAX_PENDING_HEALS)
	_save()


func _save() -> void:
	if key == "":
		return
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value("effects", "processed|" + key, processed)
	cfg.set_value("effects", "traps|" + key, pending_traps)
	cfg.set_value("effects", "heals|" + key, pending_heals)
	cfg.save(CFG_PATH)


func on_start_player_turn() -> void:
	if not bridge.active:
		return
	var main = Game.main
	var player = Game.player
	if not is_instance_valid(main) or not is_instance_valid(player) or main.tutorial.active:
		return

	if pending_heals > 0 and player.health < player.max_health:
		pending_heals -= 1
		_save()
		player.heal(HEAL_AMOUNT)

	if pending_traps.is_empty() or not traps_enabled():
		return
	var status: String = pending_traps[0]
	if _apply_trap(status):
		pending_traps.pop_front()
		_save()


func _apply_trap(status: String) -> bool:
	var board = Game.tile_board
	if not is_instance_valid(board):
		return false
	var candidates: Array = []
	for tile in board.get_tiles({sorted = true}):
		if is_instance_valid(tile) and tile.has_face() and not tile.has_status(status):
			candidates.append(tile)
	if candidates.is_empty():
		return false
	candidates.shuffle()
	for tile in candidates.slice(0, TILES_PER_TRAP):
		tile.add_status(status)
	print("[AP-Mod] trap applied: %s on %d tile(s)" % [status, mini(TILES_PER_TRAP, candidates.size())])
	return true
