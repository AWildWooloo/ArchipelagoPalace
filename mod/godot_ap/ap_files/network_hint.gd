class_name NetworkHint

# NOTE: This enum is named HintStatus (upstream GodotAP calls it Status) because
# Pronoun Palace defines its own global `Status` type, which shadows it.
enum HintStatus {
	UNSPECIFIED = 0,
	NON_PRIORITY = 10,
	AVOID = 20,
	PRIORITY = 30,

	FOUND = -2, # Special case, not actually a status value but used for the same GUI column
	NOT_FOUND = -1, # Compat, can probaly remove soon
}

static var status_names: Dictionary[HintStatus, String] = {
	HintStatus.FOUND: "Found",
	HintStatus.UNSPECIFIED: "Unspecified",
	HintStatus.NON_PRIORITY: "No Priority",
	HintStatus.AVOID: "Avoid",
	HintStatus.PRIORITY: "Priority",
	HintStatus.NOT_FOUND: "Not Found",
}
static var status_colors: Dictionary[HintStatus, AP.RichColor] = {
	HintStatus.FOUND: AP.RichColor.GREEN,
	HintStatus.UNSPECIFIED: AP.RichColor.NIL,
	HintStatus.NON_PRIORITY: AP.RichColor.SLATEBLUE,
	HintStatus.AVOID: AP.RichColor.SALMON,
	HintStatus.PRIORITY: AP.RichColor.PLUM,
	HintStatus.NOT_FOUND: AP.RichColor.RED,
}

var item: NetworkItem
var entrance: String
var status: HintStatus = HintStatus.NOT_FOUND

static func from(json: Dictionary) -> NetworkHint:
	if json["class"] != "Hint":
		return null
	var hint := NetworkHint.new()
	hint.item = NetworkItem.from_hint(json)
	if json.get("found", false):
		hint.status = HintStatus.FOUND
	else:
		hint.status = json.get("status", HintStatus.NOT_FOUND)
	hint.entrance = json.get("entrance", "")
	return hint

func is_local() -> bool:
	return item.is_local()

func make_status() -> ConsoleLabel:
	return NetworkHint.make_hint_status(status)

static func make_hint_status(targ_status: HintStatus) -> ConsoleLabel:
	var txt = NetworkHint.status_names.get(targ_status, "Unknown")
	var color: AP.RichColor = NetworkHint.status_colors.get(targ_status, AP.RichColor.RED)
	return BaseConsole.make_text(txt, "", AP.ComplexColor.as_rich(color))

static func update_hint_status(targ_status: HintStatus, part: ConsoleLabel):
	part.text = NetworkHint.status_names.get(targ_status, "Unknown")
	part.rich_color = NetworkHint.status_colors.get(targ_status, AP.RichColor.RED)

func as_plain_string() -> String:
	return "%s %s '%s' (%s) for %s at '%s'" % [
		APClient.node.conn.get_player_name(item.src_player_id),
		"found" if status == HintStatus.FOUND else "will find",
		item.get_name(), item.get_classification(),
		APClient.node.conn.get_player_name(item.dest_player_id),
		APClient.node.conn.get_gamedata_for_player(item.src_player_id).get_loc_name(item.loc_id)
	]

func _to_string():
	return "HINT(%d %d %d %d %d)" % [item.src_player_id,item.id,item.dest_player_id,item.loc_id,status]
