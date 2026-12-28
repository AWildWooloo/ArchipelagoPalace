class_name APSaveSwitcher extends Node

const CFG_PATH := "user://archipelago_connection.cfg"
const SECTION := "saves"
const NAME_PREFIX := "AP - "

var _restore_pending := false


func _ready() -> void:
	APClient.node.connected.connect(_on_connected)
	APClient.node.disconnected.connect(_on_disconnected)
	get_tree().node_added.connect(_on_node_added)
	_restore_original_save()


func _on_connected(_conn, _json) -> void:
	var target := _make_save_name()
	var current: Variant = SaveManager.get_selected_save_name()
	if current != null and str(current) == target:
		return
	_restore_pending = false

	if current != null and not str(current).begins_with(NAME_PREFIX):
		_set_original(str(current))

	if SaveManager.save_name_available(target):
		print("[AP-Mod] creating fresh save '%s'" % target)
		SaveManager.create_new_save_file(target)
	else:
		print("[AP-Mod] continuing save '%s'" % target)
	SaveManager.select_save(target)
	_skip_tutorial()


func _skip_tutorial() -> void:
	if not SaveManager.has_valid_selected_save():
		return
	var data = SaveManager.get_save_data()
	if data.seen_tutorial:
		return
	data.seen_tutorial = true
	data.seen_first_spell_select = true
	SaveManager.store_selected_save()
	print("[AP-Mod] tutorial skipped for this Archipelago save")


func _on_disconnected() -> void:
	if get_tree().root.find_child("PlayMenu", true, false) != null:
		_restore_original_save()
	else:
		_restore_pending = true


func _on_node_added(node: Node) -> void:
	if _restore_pending and node.name == &"PlayMenu" and APClient.node.status == AP.APStatus.DISCONNECTED:
		_restore_pending = false
		_restore_original_save.call_deferred()


func _make_save_name() -> String:
	var seed_part: String = APClient.node.conn.seed_name.left(8) if APClient.node.conn != null else ""
	return ("%s%s - %s" % [NAME_PREFIX, APClient.node.creds.slot, seed_part]).validate_filename()


func _restore_original_save() -> void:
	var original := _get_original()
	if original == "":
		return
	var current: Variant = SaveManager.get_selected_save_name()
	if current != null and not str(current).begins_with(NAME_PREFIX):
		_set_original("")
		return
	if not SaveManager.save_name_available(original):
		print("[AP-Mod] restoring original save '%s'" % original)
		SaveManager.select_save(original)
	_set_original("")


func _get_original() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return ""
	return cfg.get_value(SECTION, "original_save", "")


func _set_original(save_name: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value(SECTION, "original_save", save_name)
	cfg.save(CFG_PATH)
