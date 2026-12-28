import json
import pkgutil

STARTING_CHARACTER = "lexicographer"

CLEARANCE_NAMES = ["Beige", "Black", "Violet", "Blue", "Cerulean", "Teal", "Green", "Yellow", "Orange", "Red", "Hazel"]
CERULEAN = 4

ACTS = json.loads(pkgutil.get_data(__name__, "data/acts.json").decode("utf-8"))

UNLOCK_ACHIEVEMENT = {
    "jubilist": "unlock_jubilist",
    "child": "unlock_child",
    "fisher": "unlock_fisher",
    "addict": "unlock_addict",
    "cryptologist": "unlock_cryptologist",
}

CHARACTER_SPELLS = {
    "lexicographer": ("red_letter", "floppy_disk"),
    "jubilist": ("clown_cache", "praxice"),
    "child": ("t_gel", "damaged_goods"),
    "fisher": ("corkline", "fishing_rifle"),
    "addict": ("dime", "panic_button"),
    "cryptologist": ("pain_dispenser", "centennial_bulb"),
}

CLEARANCE_NEEDED = {
    "floppy_disk": CERULEAN, "praxice": CERULEAN, "damaged_goods": CERULEAN, "fishing_rifle": CERULEAN,
    "panic_button": CERULEAN, "centennial_bulb": CERULEAN, "political_compass": CERULEAN, "plusgood": CERULEAN,
    "doubleplusgood": CERULEAN,
    "red_tape": 9,
    "unlock_cryptologist": 1,
}

ALL_CHARACTER_ACHIEVEMENTS = ("good", "plusgood", "doubleplusgood")

ANY_WIN_SPELLS = ("lip_balm", "fuel_ration", "plastivore", "expired_ration")
ACT_2_SPELLS = (
    "verification_can", "dna_tweezers", "esp_blocker", "melange", "nuclear_football", "perfect_metal_carapace",
    "gurolaga", "slashfic", "twelve_gauge_clay", "polteroid", "sockpuppet", "modern_heart", "girl_chunks", "domino",
    "lucky_cat", "sobriety_test", "ten_horse_brush", "tumor", "pentameter", "cotton_candy_tampon", "rotary_dial",
    "wax_stamp", "taffy_hook", "mood_screw",
)
ACT_3_SPELLS = ("c4", "six_shooter", "sealed_packet", "vampire_teeth")

ACT_POWER = {0: 3, 1: 6, 2: 10}
FINAL_BOSS_POWER = 12
WIN_POWER_PER_CLEARANCE = 2
POWER_CAP = 0.85
