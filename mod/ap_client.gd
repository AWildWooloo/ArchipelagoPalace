class_name APClient extends RefCounted

static var node = null

const SCENE_PATH := "res://mods/archipelago/godot_ap/autoloads/archipelago.tscn"


static func ensure(tree: SceneTree):
	if is_instance_valid(node):
		return node
	var scene: PackedScene = load(SCENE_PATH)
	if scene == null:
		push_error("[AP-Mod] could not load the GodotAP client scene at %s" % SCENE_PATH)
		return null
	node = scene.instantiate()
	node.name = &"Archipelago"
	tree.root.add_child(node)
	return node
