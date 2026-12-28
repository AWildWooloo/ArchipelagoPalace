import json
import pkgutil

DATA = json.loads(pkgutil.get_data(__name__, "data/ap_data.json").decode("utf-8"))

GAME_NAME = DATA["game"]
ITEMS = DATA["items"]
LOCATIONS = DATA["locations"]
TRAP_KEYS = [i["key"] for i in ITEMS if i["kind"] == "trap"]
SPELL_KINDS = ("spell", "base_spell", "special_spell", "standard_spell")
ALL_SPELL_KEYS = sorted(i["key"] for i in ITEMS if i["kind"] in SPELL_KINDS)

ITEM_NAME_TO_ID = {i["name"]: i["id"] for i in ITEMS}
LOCATION_NAME_TO_ID = {l["name"]: l["id"] for l in LOCATIONS}
