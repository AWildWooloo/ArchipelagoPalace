extends Mod

const GAME_NAME := "Pronoun Palace"
const LABEL_BUTTON_SCENE := "res://source/ui/menu/buttons/menu_label_button.tscn"

var bridge: APBridge
var effects: APEffects


func register_callbacks(helper: CallbackHelper) -> void:
	helper.add_callback(Callbacks.MODIFY_SPELL_POOL.MAIN, _on_modify_spell_pool)
	helper.add_callback(Callbacks.SPELL_QUERY_FILTER_POOL.MAIN, _on_spell_query_filter)
	helper.add_callback(Callbacks.START_PLAYER_TURN.MAIN, _on_start_player_turn)


func _on_spell_query_filter(query, pool) -> void:
	if bridge != null:
		bridge.filter_query_pool(query, pool)


func _on_start_player_turn() -> void:
	if effects != null:
		effects.on_start_player_turn()


func _on_modify_spell_pool(pool, category = "", base_pool = {}) -> void:
	if bridge != null:
		bridge.modify_spell_pool(pool, category, base_pool)


func _ready() -> void:
	_setup.call_deferred()

func _setup() -> void:
	if APClient.ensure(get_tree()) == null:
		return
	APClient.node.AP_GAME_NAME = GAME_NAME
	AchievementManager.unlocked_achievement.connect(_on_unlocked_achievement)
	get_tree().node_added.connect(_on_node_added)
	add_child(APSaveSwitcher.new())
	add_child(APDeathLink.new())
	bridge = APBridge.new()
	add_child(bridge)
	add_child(APPopupOverride.new(bridge))
	effects = APEffects.new(bridge)
	add_child(effects)
	add_child(APTilesanity.new(bridge))
	APDataBuilder.build_if_requested()
	var existing := get_tree().root.find_child("PlayMenu", true, false)
	if existing is MenuPanel:
		_inject_menu_button.call_deferred(existing)
	var existing_title := get_tree().root.get_node_or_null("MainMenu/Title")
	if existing_title is Node2D:
		_add_title_subtitle.call_deferred(existing_title)
	print("[AP-Mod] loaded (game name: %s)" % APClient.node.AP_GAME_NAME)

func _on_unlocked_achievement(achievement: String, count: int, store: bool) -> void:
	print("[AP-Mod] achievement signal: %s x%d (new: %s)" % [achievement, count, store])

func _on_node_added(node: Node) -> void:
	if node is Player and bridge != null:
		bridge.filter_starting_spells(node)
	if node.name == &"PlayMenu" and node is MenuPanel:
		_inject_menu_button.call_deferred(node)
	if node.name == &"Title" and node is Node2D and node.get_parent() != null and node.get_parent().name == &"MainMenu":
		_add_title_subtitle.call_deferred(node)


const TITLE_WORD := "ARCHIPELAGO"
const TITLE_SHEET := "res://arte/tiles/wood_tiles_a.png"
const TITLE_FRAME := Vector2i(5, 2)
const TITLE_COLORS := ["d38974", "73a0dd", "73aa70", "b89852", "b48ece", "e67c88"]
const TITLE_TILT := [-3, 2, -1, 3, -2, 1]


func _add_title_subtitle(title: Node2D) -> void:
	if not is_instance_valid(title) or title.has_node("APSubtitle"):
		return
	var sheet: Texture2D = load(TITLE_SHEET) if ResourceLoader.exists(TITLE_SHEET) else null
	if sheet == null:
		_add_title_subtitle_text(title)
		return
	var root := Node2D.new()
	root.name = "APSubtitle"
	title.add_child(root)
	var tile_scale := 0.875
	var pitch := 27.0
	var x0 := -pitch * (TITLE_WORD.length() - 1) / 2.0
	for i in TITLE_WORD.length():
		var tile := Node2D.new()
		tile.position = Vector2(x0 + i * pitch, 74 + (2 if i % 2 else 0))
		tile.rotation = deg_to_rad(TITLE_TILT[i % TITLE_TILT.size()])
		root.add_child(tile)
		var base := Sprite2D.new()
		base.texture = sheet
		base.region_enabled = true
		base.region_rect = Rect2(TITLE_FRAME.x * 32, TITLE_FRAME.y * 32, 32, 32)
		base.scale = Vector2(tile_scale, tile_scale)
		base.modulate = Color(TITLE_COLORS[i % TITLE_COLORS.size()]).lightened(0.1)
		tile.add_child(base)
		var face := TileFace.new()
		face.face_info = FaceInfo.new()
		face.face_info.set_face([TITLE_WORD[i]])
		face.force_no_value = true
		face.scale = Vector2(tile_scale, tile_scale)
		tile.add_child(face)
		face.update_visual(false)
		_hop_tile(tile, i)


func _hop_tile(tile: Node2D, index: int) -> void:
	var rest := tile.position
	var cycle := 3.0
	var hop := 0.34
	var tween := tile.create_tween().set_loops()
	tween.tween_interval(0.6 + index * 0.09)
	tween.tween_property(tile, "position:y", rest.y - 7.0, hop * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(tile, "position:y", rest.y, hop * 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(maxf(cycle - 0.6 - index * 0.09 - hop, 0.1))


func _add_title_subtitle_text(title: Node2D) -> void:
	if not is_instance_valid(title) or title.has_node("APSubtitle"):
		return
	var label := Label.new()
	label.name = "APSubtitle"
	label.text = "ARCHIPELAGO"
	label.theme_type_variation = &"MainMenuLabel"
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.6))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(300, 28)
	label.position = Vector2(-150, 54)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(label)

func _inject_menu_button(play_menu: MenuPanel) -> void:
	if not is_instance_valid(play_menu):
		return
	var hud := play_menu.get_parent()
	if hud.has_node("ArchipelagoMenu"):
		return

	var connect_menu := APConnectMenu.new()
	connect_menu.name = "ArchipelagoMenu"
	hud.add_child(connect_menu)
	var back_button := hud.get_node_or_null("BackButton")
	if back_button != null:
		hud.move_child(connect_menu, back_button.get_index())

	var button := play_menu.get_node_or_null("ArchipelagoButton") as MainMenuButton
	if button == null:
		button = _build_button(play_menu)

	button.use_string_key = false
	button.text = "Archipelago"
	button.opens_menu = connect_menu


func _build_button(play_menu: MenuPanel) -> MainMenuButton:
	var button: MainMenuButton = null
	var reference := play_menu.get_node_or_null("LeaderboardButton") as MainMenuButton
	if reference != null:
		button = reference.duplicate(
				Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS | Node.DUPLICATE_USE_INSTANTIATION) as MainMenuButton
	if button != null:
		button.name = "ArchipelagoButton"
		button.position = Vector2(480, 185)
		play_menu.add_child(button)
		button.disabled = false
		print("[AP-Mod] built the Archipelago menu button (cloned from the Leaderboards button)")
		return button

	button = load(LABEL_BUTTON_SCENE).instantiate()
	button.name = "ArchipelagoButton"
	button.enabled_theme = &"MenuTicketRight"
	button.disabled_theme = &"MenuTicketRightDisabled"
	button.position = Vector2(480, 185)
	button.add_to_group("multipanel_position_exclude")
	play_menu.add_child(button)
	button.panel.theme_type_variation = &"MenuTicketRight"
	_match_ticket_layout(button, null)
	print("[AP-Mod] built the Archipelago menu button (from the base button scene)")
	return button


func _match_ticket_layout(button: MainMenuButton, reference) -> void:
	var panel: Control = button.panel
	if reference != null and reference.get("panel") != null:
		var ref_panel: Control = reference.panel
		panel.offset_left = ref_panel.offset_left
		panel.offset_top = ref_panel.offset_top
		panel.offset_right = ref_panel.offset_right
		panel.offset_bottom = ref_panel.offset_bottom
		if reference.get("action_glyph") != null and button.action_glyph != null:
			button.action_glyph.position = reference.action_glyph.position
	else:
		panel.offset_left = -78.0
		panel.offset_top = -30.0
		panel.offset_right = 6.0
		panel.offset_bottom = 1.0
