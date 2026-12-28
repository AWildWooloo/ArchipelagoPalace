class_name GodotAPMain extends ColorRect
## Directly opens the CommonClient Console in the current SceneTree
## Used for standalone client applications

func _ready():
	if OS.is_debug_build():
		APClient.node.cmd_manager.debug_hidden = false

	APClient.node.AP_CLIENT_VERSION = Version.val(0,1,0) # GodotAP CommonClient version
	AP.log(APClient.node.AP_CLIENT_VERSION)
	APClient.node.set_tags(["TextOnly"])
	APClient.node.AP_ITEM_HANDLING = APClient.node.ItemHandling.ALL
	APClient.node.creds.updated.connect(GodotAPMain.save_connection)
	GodotAPMain.load_connection()

	if APClient.node.output_console:
		APClient.node.close_console()
	get_window().min_size = Vector2(750,400)
	get_window().title = "AP Text Client"
	APClient.node.load_packed_console_as_scene(get_tree(), load("res://mods/archipelago/godot_ap/ui/common_client.tscn"))

static func load_connection():
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.READ)
	if not conn_info_file: return
	var ip = conn_info_file.get_line()
	var port = conn_info_file.get_line()
	var slot = conn_info_file.get_line()
	APClient.node.creds.update(ip, port, slot, "")
	conn_info_file.close()
static func save_connection(creds: APCredentials):
	DirAccess.make_dir_recursive_absolute("user://ap/")
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.WRITE)
	if not conn_info_file: return
	conn_info_file.store_line(creds.ip)
	conn_info_file.store_line(creds.port)
	conn_info_file.store_line(creds.slot)
	conn_info_file.close()
