class_name APTilesanity extends Node

const CFG_PATH := "user://archipelago_connection.cfg"
const PLASTIC_KEY := "plastic"

var bridge: APBridge
var _busy := false


func _init(p_bridge: APBridge) -> void:
	bridge = p_bridge


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


static func enforce_setting() -> bool:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	return bool(cfg.get_value("options", "enforce_tilesanity", true))


static func set_enforce_setting(value: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value("options", "enforce_tilesanity", value)
	cfg.save(CFG_PATH)


func is_enforcing() -> bool:
	if not bridge.active or not bridge.slot.get("tilesanity", false) or not enforce_setting():
		return false
	var main = Game.main
	return not (is_instance_valid(main) and main.tutorial.active)


func _on_node_added(node: Node) -> void:
	if node is Tile and not node.is_preview:
		if not node.updated.is_connected(_on_tile_updated.bind(node)):
			node.updated.connect(_on_tile_updated.bind(node))
		_enforce.call_deferred(node)


func _on_tile_updated(tile: Tile) -> void:
	_enforce(tile)


func _locked(key: String) -> bool:
	return bridge.tile_keys.has(key) and not bridge.received_tiles.has(key)


func _enforce(tile: Tile) -> void:
	if _busy or not is_instance_valid(tile) or tile.tile_info == null or not is_enforcing():
		return
	_busy = true
	if tile.type == Globals.TileType.DEFENSE and _locked(PLASTIC_KEY):
		tile.tile_info.set_type(Globals.TileType.DAMAGE)
	for id in tile.get_status_ids():
		if id != PLASTIC_KEY and _locked(id):
			tile.remove_status(id)
	_busy = false
