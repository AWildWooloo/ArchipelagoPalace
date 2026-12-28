from dataclasses import dataclass

from Options import Choice, DeathLink, DefaultOnToggle, OptionGroup, OptionSet, PerGameCommonOptions, Range, Toggle

from .data import ALL_SPELL_KEYS, TRAP_KEYS


class Goal(Choice):
    """What you need to do to complete your multiworld.
    beat_run: win any one run.
    beat_run_with_characters: win a run with X different characters.
    beat_run_at_difficulty_with_characters: win a run at a given clearance with X different characters."""
    display_name = "Goal"
    option_beat_run = 0
    option_beat_run_with_characters = 1
    option_beat_run_at_difficulty_with_characters = 2
    default = 0


class GoalCharacterCount(Range):
    """This sets how many characters you need to get a win with, if the goal is "beat_run_with_characters" or "beat_run_at_difficulty_with_characters".
    The maximum is 6, unless "Include the Hidden Character" is on, then the maximum is 7."""
    display_name = "Goal Character Count"
    range_start = 1
    range_end = 7
    default = 3


class GoalDifficulty(Range):
    """The clearance (difficulty) you have to beat if you picked the "beat_run_at_difficulty_with_characters" goal. 0 is the lowest clearance."""
    display_name = "Clearance Goal"
    range_start = 0
    range_end = 10
    default = 4


class StartingCharacter(Choice):
    """The character you can play as at the start. Every other character has to be unlocked.
    With "Characters as Items" on, the others (including the Lexicographer, if she is not the one you start with) are items.
    With it off, the other characters unlock as normal, but the Lexicographer is unlocked by the achievement that would normally unlock your starting character.
    Picking the hidden character turns on "Include the Hidden Character".
    "Random" picks any of the characters, the hidden one too. "Random Included" picks only among the "Included Characters" you listed (or the six regular characters if you listed none).
    The starting character is always part of the game, even if it is not in the "Included Characters" list."""
    display_name = "Starting Character"
    option_lexicographer = 0
    option_jubilist = 1
    option_child = 2
    option_fisher = 3
    option_addict = 4
    option_cryptologist = 5
    option_hidden_character = 6
    option_random_included = 7
    default = 0


class IncludeEx(Toggle):
    """Include the hidden character in the pool. Wins as that character become checks, and count toward the goal."""
    display_name = "Include the Hidden Character"


class CharacterUnlocks(DefaultOnToggle):
    """Locked characters (Child, Jubilist, Fisher, Addict, Cryptologist, and the Hidden Character if included) become items.
    Their unlock achievements are still checks, but the character is only playable once it is sent."""
    display_name = "Characters as Items"


class ClearanceChecks(Range):
    """How many clearance (difficulty) levels count as checks for each character.
    Every character gets one check for winning a run at each clearance, starting from the lowest.
    With 4, a win at clearance 0, 1, 2 and 3 is a check for every character (clearances above that are not checks).
    A higher number means more checks, and longer runs to finish them.
    This is raised automatically if your goal needs a higher clearance."""
    display_name = "Clearance Checks"
    range_start = 1
    range_end = 11
    default = 4


class IncludedCharacters(OptionSet):
    """Which characters are part of this game. Leave it empty for all of them.
    Only the characters you list get win checks, and the starting character is always included.
    Characters you leave out are not part of the multiworld: they are not items, and their wins are not checks.
    Good, Plusgood and Doubleplusgood need a win with every character, so they are removed unless all of them are included.
    The hidden character is controlled separately by "Include Hidden Character"."""
    display_name = "Included Characters"
    valid_keys = frozenset(["lexicographer", "jubilist", "child", "fisher", "addict", "cryptologist"])


class IncludedClearances(OptionSet):
    """Exactly which clearances (difficulties) have a win check for each character. Leave it empty to use "Clearance Checks" instead.
    Names: Beige, Black, Violet, Blue, Cerulean, Teal, Green, Yellow, Orange, Red, Hazel.
    For example, Cerulean and Green gives every character two win checks and nothing else.
    The mod opens the clearances you list directly, so you can go straight to Cerulean, then Green, without playing the ones below.
    Good, Plusgood and Doubleplusgood are removed when the list skips clearances.
    Checks that need a clearance above your highest listed one are removed."""
    display_name = "Included Clearances"
    valid_keys = frozenset(["Beige", "Black", "Violet", "Blue", "Cerulean", "Teal", "Green", "Yellow", "Orange", "Red", "Hazel"])


class ShadowChecks(Toggle):
    """Meeting and defeating each shadow are checks."""
    display_name = "Shadow Checks"
    default = 1


class DisableSlurCheck(DefaultOnToggle):
    """Removes the check for unlocking the JO Permit spell. The game unlocks it when you submit a word it counts as a slur, which many players would rather not do.
    On (the default): that one check is removed from the multiworld. If a slur is submitted anyway, the game says so and nothing is sent.
    Off: the check stays in the multiworld.
    The JO Permit item stays in the item pool either way, and the "Take JO Permit" check is not affected."""
    display_name = "Disable Slur Submitted Check?"


class IncludeSkinnerBox(Toggle):
    """Adds the check for unlocking the Skinner Box spell. The game unlocks it after playing for 8 hours in total, which is slow to reach in a multiworld.
    Off (the default): that one check is removed from the multiworld.
    On: the check is included.
    The Skinner Box item stays in the item pool either way, and the "Take Skinner Box" check is not affected."""
    display_name = "Include Skinner Box Check?"


class IncludeUniqueWords(Toggle):
    """Adds the check for the "Quality of Life Adjustment" achievement, which the game gives after spelling 500 unique words. That takes a very long time.
    Off (the default): that one check is removed from the multiworld.
    On: the check is included."""
    display_name = "Include 500 Unique Words Check?"


class BaseSpells(Toggle):
    """Each character's starting spell goes into the item pool instead of being given for free."""
    display_name = "Base/Starter Spells in Pool"


class SpecialSpells(Toggle):
    """Spells the game normally hands out on its own (upgrade forms, gifts, caches and similar) go into the item pool; you only get them once they are sent."""
    display_name = "Special Spells in Pool"


class StandardSpells(Toggle):
    """The spells every save can already offer (Fake ID, Shift Cipher, ...) go into the item pool; you only get them once they are sent."""
    display_name = "Standard Spells in Pool"


class StartingSpells(Range):
    """How many random standard spells you start with when "Standard Spells in Pool" is on.
    At 0 (the default) every standard spell is shuffled into the multiworld, and you start with no spells available."""
    display_name = "Starting Spells"
    range_start = 0
    range_end = 10
    default = 0


class AllowDuplicates(Toggle):
    """Allows the same spell to show up multiple times in the same run, even if you have already taken it before."""
    display_name = "Allow Duplicate Spells"


class ExcludedSpells(OptionSet):
    """Spells that are never put in the item pool and stay freely available, whichever groups are on. Use the spell ids, e.g. fake_id."""
    display_name = "Excluded Spells"
    valid_keys = frozenset(ALL_SPELL_KEYS)


class Tilesanity(Toggle):
    """You only have plain wood tiles; special helpful tile types (Plastic, Crit, ...) are items in the pool."""
    display_name = "Tilesanity"


class Traps(Toggle):
    """Replace some filler with traps that put negative statuses on your tiles."""
    display_name = "Traps"


class TrapPercentage(Range):
    """Percent of the filler items that become traps (needs Traps)."""
    display_name = "Trap Percentage"
    range_start = 0
    range_end = 100
    default = 5


class TrapTypes(OptionSet):
    """Which negative tile statuses may be used as traps."""
    display_name = "Trap Types"
    valid_keys = frozenset(TRAP_KEYS)
    default = frozenset(TRAP_KEYS)


class ItemNotifications(DefaultOnToggle):
    """Show a popup in game when another player sends you an item, naming the item and who sent it.
    Your own finds always get a popup. Popups appear at the same moments as achievement popups, and only a handful are queued at once,
    so some can be skipped (for example a big release, or items that arrive while you are disconnected).
    For 100% accurate information on what you have received, use a normal Archipelago tracker or the text client."""
    display_name = "Item Notifications"


class DeathLinkAmnesty(Range):
    """Needs Death Link. When other players die, you die right away, unless this number is above 0.
    If it is set to 5, other players with Death Link on have to die 6 times before you die (then the count starts over).
    At 0, every death you receive kills you."""
    display_name = "Death Link Reverse Amnesty"
    range_start = 0
    range_end = 10
    default = 0


@dataclass
class PronounPalaceOptions(PerGameCommonOptions):
    goal: Goal
    goal_character_count: GoalCharacterCount
    goal_difficulty: GoalDifficulty
    starting_character: StartingCharacter
    item_notifications: ItemNotifications
    include_ex: IncludeEx
    clearance_checks: ClearanceChecks
    included_clearances: IncludedClearances
    included_characters: IncludedCharacters
    shadow_checks: ShadowChecks
    disable_slur_check: DisableSlurCheck
    include_skinner_box: IncludeSkinnerBox
    include_unique_words: IncludeUniqueWords
    character_unlocks: CharacterUnlocks
    base_spells: BaseSpells
    standard_spells: StandardSpells
    special_spells: SpecialSpells
    allow_duplicates: AllowDuplicates
    starting_spells: StartingSpells
    excluded_spells: ExcludedSpells
    tilesanity: Tilesanity
    traps: Traps
    trap_percentage: TrapPercentage
    trap_types: TrapTypes
    death_link: DeathLink
    death_link_amnesty: DeathLinkAmnesty


OPTION_GROUPS = [
    OptionGroup("Check Settings", [IncludeEx, IncludedCharacters, ClearanceChecks, IncludedClearances, ShadowChecks, DisableSlurCheck, IncludeSkinnerBox, IncludeUniqueWords]),
    OptionGroup("Pool and Spell Settings", [
        CharacterUnlocks, BaseSpells, StandardSpells, SpecialSpells,
        AllowDuplicates, StartingSpells, ExcludedSpells,
    ]),
    OptionGroup("Traps and Death Link", [
        Tilesanity, Traps, TrapPercentage, TrapTypes, DeathLink, DeathLinkAmnesty,
    ]),
]
