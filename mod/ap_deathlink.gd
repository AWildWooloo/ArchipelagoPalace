class_name APDeathLink extends Node

const DEATH_CAUSE := "ran out of health in the Palace"

var enabled := false
var amnesty := 0
var amnesty_used := 0
var pending_kill := false
var pending_source := ""

var _hooked_player = null
var _death_sent_for = null
var _receiving := false
var _killing := false


func _ready() -> void:
	APClient.node.connected.connect(_on_connected)
	APClient.node.disconnected.connect(_on_disconnected)


func _on_connected(conn, _json) -> void:
	var slot_data: Dictionary = conn.slot_data
	enabled = bool(slot_data.get("death_link", false))
	amnesty = int(slot_data.get("death_link_amnesty", 0))
	amnesty_used = 0
	pending_kill = false
	APClient.node.set_deathlink(enabled)
	if enabled and not conn.deathlink.is_connected(_on_deathlink):
		conn.deathlink.connect(_on_deathlink)
	print("[AP-Mod] DeathLink ", "on" if enabled else "off", " (amnesty ", amnesty, ")")


func _on_disconnected() -> void:
	enabled = false
	pending_kill = false
	_unhook_player()


func _on_deathlink(source: String, cause: String, _json: Dictionary) -> void:
	if not enabled:
		return
	if amnesty_used < amnesty:
		amnesty_used += 1
		print("[AP-Mod] DeathLink from ", source, " forgiven (", amnesty_used, "/", amnesty, ")")
		return
	amnesty_used = 0
	pending_kill = true
	pending_source = source
	print("[AP-Mod] DeathLink from ", source, ": ", cause)


func _process(_delta: float) -> void:
	if not enabled or APClient.node.status != APClient.node.APStatus.PLAYING:
		return
	_track_player()
	if pending_kill and not _killing:
		_try_kill()


func _track_player() -> void:
	var player = Game.player
	if player == _hooked_player:
		return
	_unhook_player()
	if is_instance_valid(player):
		_hooked_player = player
		player.health_changed.connect(_on_player_health_changed)


func _unhook_player() -> void:
	if is_instance_valid(_hooked_player) and _hooked_player.health_changed.is_connected(_on_player_health_changed):
		_hooked_player.health_changed.disconnect(_on_player_health_changed)
	_hooked_player = null


func _on_player_health_changed() -> void:
	var player = _hooked_player
	if not is_instance_valid(player) or not player.is_dead:
		return
	if _death_sent_for == player or _receiving:
		return
	_death_sent_for = player
	if APClient.node.conn and APClient.node.is_deathlink():
		APClient.node.conn.send_deathlink(DEATH_CAUSE)


func _try_kill() -> void:
	var main = Game.main
	var player = Game.player
	if not is_instance_valid(main) or not is_instance_valid(player):
		return
	if main.run_is_finished or not main.is_battle or not main.is_player_turn:
		return
	if main.interrupting_player or main.toggling_pause or player.is_dead or player.is_flinching:
		return
	_killing = true
	pending_kill = false
	_receiving = true
	_death_sent_for = player
	await player.hurt(player.max_health + 999, Globals.DamageType.PIERCING, true)
	_receiving = false
	_killing = false
