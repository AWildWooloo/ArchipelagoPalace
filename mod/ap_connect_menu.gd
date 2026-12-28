class_name APConnectMenu extends MenuPanel

const SAVE_PATH := "user://archipelago_connection.cfg"
const FIELD_FONT_SIZE := 9
const LABEL_FONT_SIZE := 8

var server_edit: LineEdit
var slot_edit: LineEdit
var password_edit: LineEdit
var traps_check: CheckBox
var tilesanity_check: CheckBox
var status_label: Label
var connect_button: Button
var disconnect_button: Button
var _last_refusal := ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_screen_menu = true

	var position_root := Control.new()
	position_root.name = "PositionRoot"
	position_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(position_root)

	var ticket := Panel.new()
	ticket.name = "Panel"
	ticket.theme_type_variation = &"MenuTicketBottom"
	ticket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticket.position = Vector2(130, 21)
	ticket.size = Vector2(221, 253)
	position_root.add_child(ticket)
	panel = ticket

	anim = AnimationPlayer.new()
	anim.name = "AnimationPlayer"
	add_child(anim)
	anim.add_animation_library("", _make_animations())

	_build_contents(ticket)


func _make_animations() -> AnimationLibrary:
	var lib := AnimationLibrary.new()

	var reset := Animation.new()
	reset.length = 0.001
	var t := reset.add_track(Animation.TYPE_VALUE)
	reset.track_set_path(t, NodePath("PositionRoot:position"))
	reset.track_insert_key(t, 0.0, Vector2(0, 0))
	lib.add_animation(&"RESET", reset)

	var appear_anim := Animation.new()
	appear_anim.length = 0.3
	t = appear_anim.add_track(Animation.TYPE_VALUE)
	appear_anim.track_set_path(t, NodePath("PositionRoot:position"))
	appear_anim.track_insert_key(t, 0.0, Vector2(0, 249), 0.3077861)
	appear_anim.track_insert_key(t, 0.2, Vector2(0, -4), 2.0705302)
	appear_anim.track_insert_key(t, 0.3, Vector2(0, 0), 1.0)
	lib.add_animation(&"appear", appear_anim)

	var disappear_anim := Animation.new()
	disappear_anim.length = 0.3
	t = disappear_anim.add_track(Animation.TYPE_VALUE)
	disappear_anim.track_set_path(t, NodePath("PositionRoot:position"))
	disappear_anim.track_insert_key(t, 0.0, Vector2(0, 0), 0.3077861)
	disappear_anim.track_insert_key(t, 0.1, Vector2(0, -4), 2.0705302)
	disappear_anim.track_insert_key(t, 0.3, Vector2(0, 249), 1.0)
	lib.add_animation(&"disappear", disappear_anim)

	return lib


func _build_contents(parent: Control) -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(box)

	var title := Label.new()
	title.text = "Archipelago"
	title.theme_type_variation = &"MainMenuLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	server_edit = _add_field(box, "Server", "archipelago.gg:38281")
	slot_edit = _add_field(box, "Slot name", "Player")
	password_edit = _add_field(box, "Password (optional)", "Password")
	password_edit.secret = true

	var checks := HBoxContainer.new()
	checks.add_theme_constant_override("separation", 4)
	box.add_child(checks)

	traps_check = CheckBox.new()
	traps_check.text = "Apply traps"
	traps_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	traps_check.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	traps_check.custom_minimum_size = Vector2(0, 16)
	traps_check.button_pressed = APEffects.traps_enabled()
	traps_check.toggled.connect(func(on: bool) -> void: APEffects.set_traps_enabled(on))
	checks.add_child(traps_check)

	tilesanity_check = CheckBox.new()
	tilesanity_check.text = "Tilesanity"
	tilesanity_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tilesanity_check.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	tilesanity_check.custom_minimum_size = Vector2(0, 16)
	tilesanity_check.button_pressed = APTilesanity.enforce_setting()
	tilesanity_check.toggled.connect(func(on: bool) -> void: APTilesanity.set_enforce_setting(on))
	checks.add_child(tilesanity_check)

	status_label = Label.new()
	status_label.text = "Not connected"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(0, 20)
	status_label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	box.add_child(status_label)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	box.add_child(buttons)

	connect_button = _make_button("Connect", _on_connect_pressed)
	connect_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(connect_button)

	disconnect_button = _make_button("Disconnect", _on_disconnect_pressed)
	disconnect_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(disconnect_button)


func _make_button(label_text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.add_theme_font_size_override("font_size", FIELD_FONT_SIZE)
	button.custom_minimum_size = Vector2(0, 16)
	button.pressed.connect(callback)
	return button


func _add_field(box: VBoxContainer, label_text: String, placeholder: String) -> LineEdit:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	box.add_child(label)
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	edit.select_all_on_focus = true
	edit.add_theme_font_size_override("font_size", FIELD_FONT_SIZE)
	edit.custom_minimum_size = Vector2(0, 16)
	edit.text_submitted.connect(func(_t: String) -> void: _on_connect_pressed())
	box.add_child(edit)
	return edit


func _ready() -> void:
	super._ready()
	_load_saved()
	APClient.node.status_updated.connect(_refresh_status)
	APClient.node.connected.connect(_on_ap_connected)
	APClient.node.connectionrefused.connect(_on_ap_refused)
	APClient.node.disconnected.connect(_refresh_status)
	_refresh_status()


func get_focus_controls() -> Array[Control]:
	return [server_edit, slot_edit, password_edit, traps_check, tilesanity_check, connect_button, disconnect_button]


func _parse_server() -> Array:
	var text := server_edit.text.strip_edges()
	if text == "":
		text = "archipelago.gg:38281"
	for prefix in ["wss://", "ws://"]:
		if text.begins_with(prefix):
			text = text.trim_prefix(prefix)
	var port := "38281"
	var host := text
	var colon := text.rfind(":")
	if colon != -1:
		host = text.substr(0, colon)
		port = text.substr(colon + 1)
	return [host, port]


func _on_connect_pressed() -> void:
	var slot := slot_edit.text.strip_edges()
	if slot == "":
		status_label.text = "Enter a slot name."
		return
	var parsed := _parse_server()
	_save_current()
	_last_refusal = ""
	status_label.text = "Connecting..."
	APClient.node.ap_connect(parsed[0], parsed[1], slot, password_edit.text)


func _on_disconnect_pressed() -> void:
	_last_refusal = ""
	APClient.node.ap_disconnect()


func _on_ap_connected(_conn, _json) -> void:
	_refresh_status()


func _on_ap_refused(_conn, json: Dictionary) -> void:
	var errors: Array = json.get("errors", [])
	_last_refusal = "Refused: %s" % ", ".join(errors) if not errors.is_empty() else "Connection refused."
	status_label.text = _last_refusal


func _refresh_status() -> void:
	if status_label == null:
		return
	var s: int = APClient.node.status
	match s:
		APClient.node.APStatus.DISCONNECTED:
			status_label.text = _last_refusal if _last_refusal != "" else "Not connected"
		APClient.node.APStatus.SOCKET_CONNECTING, APClient.node.APStatus.CONNECTING, APClient.node.APStatus.CONNECTED:
			status_label.text = "Connecting..."
		APClient.node.APStatus.PLAYING:
			status_label.text = "Connected as %s" % APClient.node.creds.slot
		APClient.node.APStatus.DISCONNECTING:
			status_label.text = "Disconnecting..."
	connect_button.disabled = s == APClient.node.APStatus.PLAYING
	disconnect_button.disabled = s == APClient.node.APStatus.DISCONNECTED


func _load_saved() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	server_edit.text = cfg.get_value("connection", "server", "")
	slot_edit.text = cfg.get_value("connection", "slot", "")


func _save_current() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("connection", "server", server_edit.text.strip_edges())
	cfg.set_value("connection", "slot", slot_edit.text.strip_edges())
	cfg.save(SAVE_PATH)
