class_name ItemArtCatalog
extends RefCounted
## Die Liste aller Item-Bilder: Dateiname (Item-ID), Form, Farbe und Zeichnung.
## Form und Farbe der Ausrüstung stehen hier fest eingetragen (abgelesen aus
## `src/config/items/<id>.tres`), damit das Werkzeug ohne die Configs läuft. Ändert sich dort
## eine Form oder Farbe, muss sie hier nachgezogen und neu gebacken werden.

const SINGLE: PackedStringArray = ["X"]
const TALL_2: PackedStringArray = ["X", "X"]
const WIDE_2: PackedStringArray = ["XX"]
const WIDE_3: PackedStringArray = ["XXX"]
const BOOT: PackedStringArray = ["X.", "XX"]
const SQUARE: PackedStringArray = ["XX", "XX"]
const TALL_BLOCK: PackedStringArray = ["XX", "XX", "XX"]
const STAFF_3: PackedStringArray = ["X", "X", "X"]
const STAFF_4: PackedStringArray = ["X", "X", "X", "X"]
const STAFF_T: PackedStringArray = ["XXX", ".X.", ".X.", ".X."]

## Item-Farben nach Herkunft (`ItemDef.color`).
const COPPER: Color = Color(0.54, 0.32, 0.19)
const IRON: Color = Color(0.5, 0.53, 0.6)
const WARLOCK: Color = Color(0.36, 0.22, 0.5)
const DEATHKNIGHT: Color = Color(0.24, 0.31, 0.42)
const WOOD: Color = Color(0.45, 0.33, 0.22)
const SOUL_SHEPHERD: Color = Color(0.2, 0.36, 0.46)

## Akzent je Herkunft: Steine, Augen und Zeichen im Bild.
const COPPER_ACCENT: Color = Color(0.3, 0.78, 0.72)
const IRON_ACCENT: Color = Color(0.55, 0.78, 0.98)
const WARLOCK_ACCENT: Color = Color(0.6, 0.92, 0.42)
const DEATHKNIGHT_ACCENT: Color = Color(0.62, 0.92, 1.0)

## Akzent der Stabköpfe: Lesezeichen, Schwingung, Kristalle, Linse.
const BOOKMARK: Color = Color(0.8, 0.25, 0.22)
const RESONANCE: Color = Color(0.98, 0.86, 0.45)
const CRYSTAL: Color = Color(0.45, 0.82, 0.98)
const LENS: Color = Color(1.0, 0.7, 0.28)
const RUNE_WEAVE: Color = Color(0.45, 0.85, 0.8)
const SOUL_LIGHT: Color = Color(0.55, 0.9, 1.0)

## Akzentfarbe der Fertigkeits-Rune.
const SKILL_RUNE_COLOR: Color = Color(0.86, 0.36, 0.14)
## Die Unterstützungs-Runen in der Reihenfolge des PRD (5.4); die Farben stehen in
## `get_support_rune_color()`.
const SUPPORT_RUNE_IDS: PackedStringArray = [
	"multi_projectile",
	"pierce",
	"fire_ring",
	"burst",
	"swift_projectiles",
	"heavy_ember",
	"rapid_fire",
	"frost_conversion",
	"lightning_conversion",
	"branching",
	"fork_strike",
	"surge",
	"ricochet",
	"seeking",
	"lens",
	"expansion",
	"lingering",
	"pulsing",
	"vortex",
	"blood_magic",
	"storm_step",
	"cold_precision",
	"all_on_crit",
	"life_spring",
	"focus_beam",
	"split_beam",
	"pack",
	"burnout",
	"chain_fuse",
	"pull",
	"delayed_blast",
	"reverb",
	"death_spark",
	"overcharge",
]
const RUNE_MAX_LEVEL: int = 3


static func get_entries() -> Array[ItemArtEntry]:
	var entries: Array[ItemArtEntry] = []
	entries.append_array(get_equipment_entries())
	entries.append_array(get_staff_entries())
	entries.append_array(get_rune_entries())
	return entries


## Die 31 Ausrüstungsteile, Zeichnung je Item nach der Tabelle in PRD 8.4.
static func get_equipment_entries() -> Array[ItemArtEntry]:
	return [
		_equipment(
			"copper_boots", BOOT, COPPER, ItemArtEntry.Motif.BOOTS, ItemArtEntry.Style.PLAIN
		),
		_equipment(
			"copper_gloves", SQUARE, COPPER, ItemArtEntry.Motif.GLOVES, ItemArtEntry.Style.PLAIN
		),
		_equipment(
			"copper_legs", TALL_BLOCK, COPPER, ItemArtEntry.Motif.GREAVES, ItemArtEntry.Style.PLAIN
		),
		_equipment(
			"copper_necklace", TALL_2, COPPER, ItemArtEntry.Motif.NECKLACE, ItemArtEntry.Style.PLAIN
		),
		_equipment(
			"copper_ring", SINGLE, COPPER, ItemArtEntry.Motif.RING, ItemArtEntry.Style.PLAIN
		),
		_equipment(
			"copper_signet_ring",
			SINGLE,
			COPPER,
			ItemArtEntry.Motif.SIGNET_RING,
			ItemArtEntry.Style.PLAIN
		),
		_equipment(
			"deathknight_amulet",
			SINGLE,
			DEATHKNIGHT,
			ItemArtEntry.Motif.AMULET,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"deathknight_boots",
			BOOT,
			DEATHKNIGHT,
			ItemArtEntry.Motif.BOOTS,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"deathknight_gauntlets",
			SQUARE,
			DEATHKNIGHT,
			ItemArtEntry.Motif.GLOVES,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"deathknight_greaves",
			TALL_BLOCK,
			DEATHKNIGHT,
			ItemArtEntry.Motif.GREAVES,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"deathknight_harness",
			TALL_BLOCK,
			DEATHKNIGHT,
			ItemArtEntry.Motif.CUIRASS,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"deathknight_helm",
			SQUARE,
			DEATHKNIGHT,
			ItemArtEntry.Motif.HELMET,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"deathknight_pauldrons",
			WIDE_3,
			DEATHKNIGHT,
			ItemArtEntry.Motif.SHOULDERS,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"deathknight_signet",
			SINGLE,
			DEATHKNIGHT,
			ItemArtEntry.Motif.SIGNET_RING,
			ItemArtEntry.Style.GRIM
		),
		_equipment(
			"gear_chest", TALL_BLOCK, IRON, ItemArtEntry.Motif.CUIRASS, ItemArtEntry.Style.PLATED
		),
		_equipment("iron_boots", BOOT, IRON, ItemArtEntry.Motif.BOOTS, ItemArtEntry.Style.PLATED),
		_equipment(
			"iron_gloves", SQUARE, IRON, ItemArtEntry.Motif.GLOVES, ItemArtEntry.Style.PLATED
		),
		_equipment(
			"iron_greaves", TALL_BLOCK, IRON, ItemArtEntry.Motif.GREAVES, ItemArtEntry.Style.PLATED
		),
		_equipment("iron_hat", SQUARE, COPPER, ItemArtEntry.Motif.HAT, ItemArtEntry.Style.PLAIN),
		_equipment(
			"iron_helmet", SQUARE, IRON, ItemArtEntry.Motif.HELMET, ItemArtEntry.Style.PLATED
		),
		_equipment(
			"iron_pauldrons", WIDE_3, IRON, ItemArtEntry.Motif.SHOULDERS, ItemArtEntry.Style.PLATED
		),
		_equipment(
			"iron_shoulders", WIDE_3, COPPER, ItemArtEntry.Motif.SHOULDERS, ItemArtEntry.Style.PLAIN
		),
		_equipment(
			"warlock_boots", WIDE_2, WARLOCK, ItemArtEntry.Motif.SHOES, ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_chestplate",
			TALL_BLOCK,
			WARLOCK,
			ItemArtEntry.Motif.ROBE,
			ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_claws", SQUARE, WARLOCK, ItemArtEntry.Motif.CLAWS, ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_gloves", SQUARE, WARLOCK, ItemArtEntry.Motif.GLOVES, ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_helm", SQUARE, WARLOCK, ItemArtEntry.Motif.HOOD, ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_necklace",
			SINGLE,
			WARLOCK,
			ItemArtEntry.Motif.AMULET,
			ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_pauldrons",
			WIDE_3,
			WARLOCK,
			ItemArtEntry.Motif.SHOULDERS,
			ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_ring", SINGLE, WARLOCK, ItemArtEntry.Motif.RING, ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_treads", BOOT, WARLOCK, ItemArtEntry.Motif.BOOTS, ItemArtEntry.Style.ARCANE
		),
		_equipment(
			"warlock_trousers",
			TALL_BLOCK,
			WARLOCK,
			ItemArtEntry.Motif.TROUSERS,
			ItemArtEntry.Style.ARCANE
		),
	]


## Die Stäbe (PRD 4.3 und die zwei Boss-Stäbe vom 30.11.2026), aufrecht mit dem Kopf oben. Die
## zwei neuen nutzen vorerst die Köpfe Kristalle und Linse in eigenen Farben.
static func get_staff_entries() -> Array[ItemArtEntry]:
	return [
		ItemArtEntry.create(
			"novice_staff",
			STAFF_3,
			WOOD,
			ItemArtEntry.Motif.STAFF_PLAIN,
			ItemArtEntry.Style.PLAIN,
			COPPER_ACCENT
		),
		ItemArtEntry.create(
			"copper_staff",
			STAFF_3,
			COPPER,
			ItemArtEntry.Motif.STAFF_BOOK,
			ItemArtEntry.Style.PLAIN,
			BOOKMARK
		),
		ItemArtEntry.create(
			"iron_staff_resonance",
			STAFF_4,
			IRON,
			ItemArtEntry.Motif.STAFF_TUNING_FORK,
			ItemArtEntry.Style.PLATED,
			RESONANCE
		),
		ItemArtEntry.create(
			"iron_staff_volley",
			STAFF_4,
			IRON,
			ItemArtEntry.Motif.STAFF_CRYSTALS,
			ItemArtEntry.Style.PLATED,
			CRYSTAL
		),
		ItemArtEntry.create(
			"warlock_staff",
			STAFF_4,
			WARLOCK,
			ItemArtEntry.Motif.STAFF_LENS,
			ItemArtEntry.Style.ARCANE,
			LENS
		),
		ItemArtEntry.create(
			"deathknight_staff",
			STAFF_T,
			DEATHKNIGHT,
			ItemArtEntry.Motif.STAFF_SKULL,
			ItemArtEntry.Style.GRIM,
			DEATHKNIGHT_ACCENT
		),
		ItemArtEntry.create(
			"deathknight_rune_staff",
			STAFF_4,
			DEATHKNIGHT,
			ItemArtEntry.Motif.STAFF_CRYSTALS,
			ItemArtEntry.Style.GRIM,
			RUNE_WEAVE
		),
		ItemArtEntry.create(
			"soul_shepherd_staff",
			STAFF_4,
			SOUL_SHEPHERD,
			ItemArtEntry.Motif.STAFF_LENS,
			ItemArtEntry.Style.ARCANE,
			SOUL_LIGHT
		),
	]


## Eine runde Fertigkeits-Rune und je Unterstützungs-Rune drei Stufen (PRD 5.4).
static func get_rune_entries() -> Array[ItemArtEntry]:
	var entries: Array[ItemArtEntry] = [
		ItemArtEntry.create_rune(
			"skill_rune_fireball", SKILL_RUNE_COLOR, ItemArtEntry.Motif.SKILL_RUNE, "fireball", 0
		),
		# Kettenblitz (PRD Kettenblitz/Pulsschlag 5.1): die Akzentfarbe seiner Rune (Sturmgelb).
		ItemArtEntry.create_rune(
			"skill_rune_chain_lightning",
			Color(1.0, 0.84, 0.28),
			ItemArtEntry.Motif.SKILL_RUNE,
			"chain_lightning",
			0
		),
		# Pulsschlag (PRD Kettenblitz/Pulsschlag 5.2): die Akzentfarbe seiner Rune (tiefes Glutrot).
		ItemArtEntry.create_rune(
			"skill_rune_pulse", Color(0.78, 0.12, 0.1), ItemArtEntry.Motif.SKILL_RUNE, "pulse", 0
		),
		# Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.1): die Akzentfarbe ihrer Rune
		# (Gletscherweiß).
		ItemArtEntry.create_rune(
			"skill_rune_frost_lance",
			Color(0.86, 0.95, 1.0),
			ItemArtEntry.Motif.SKILL_RUNE,
			"frost_lance",
			0
		),
		# Glutstrahl (PRD Zauber, Auslöser, Runenwörter 4.2): die Akzentfarbe seiner Rune (Weißglut).
		ItemArtEntry.create_rune(
			"skill_rune_ember_beam",
			Color(1.0, 0.88, 0.6),
			ItemArtEntry.Motif.SKILL_RUNE,
			"ember_beam",
			0
		),
		# Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3): die Akzentfarbe ihrer Rune
		# (Geisterorange).
		ItemArtEntry.create_rune(
			"skill_rune_ember_spirits",
			Color(1.0, 0.6, 0.3),
			ItemArtEntry.Motif.SKILL_RUNE,
			"ember_spirits",
			0
		),
		# Runenmine (PRD Zauber, Auslöser, Runenwörter 4.4): die Akzentfarbe ihrer Rune
		# (Bernsteinrot).
		ItemArtEntry.create_rune(
			"skill_rune_rune_mine",
			Color(0.85, 0.3, 0.15),
			ItemArtEntry.Motif.SKILL_RUNE,
			"rune_mine",
			0
		),
	]
	for rune_id in SUPPORT_RUNE_IDS:
		for level in range(1, RUNE_MAX_LEVEL + 1):
			entries.append(
				ItemArtEntry.create_rune(
					"rune_%s_%d" % [rune_id, level],
					get_support_rune_color(rune_id),
					ItemArtEntry.Motif.SUPPORT_RUNE,
					rune_id,
					level
				)
			)
	return entries


## Die Akzentfarbe einer Unterstützungs-Rune (Regel 14): jede in einem eigenen Farbton.
static func get_support_rune_color(rune_id: String) -> Color:
	match rune_id:
		"multi_projectile":
			return Color(0.3, 0.68, 0.38)
		"pierce":
			return Color(0.24, 0.68, 0.8)
		"fire_ring":
			return Color(0.92, 0.72, 0.2)
		"burst":
			return Color(0.82, 0.2, 0.26)
		"swift_projectiles":
			return Color(0.36, 0.48, 0.94)
		"heavy_ember":
			return Color(0.62, 0.36, 0.84)
		"rapid_fire":
			return Color(0.92, 0.44, 0.7)
		# Wechsel-Runen: die Akzentfarbe ihres Elements (`element_config.tres`).
		"frost_conversion":
			return Color(0.623529, 0.952941, 0.917647)
		"lightning_conversion":
			return Color(0.956863, 0.878431, 0.301961)
		# Runen für Kette und Geschosse (PRD Kettenblitz/Pulsschlag 6): Farbtöne, die die anderen
		# Runen noch nicht haben (Limette, Orange, Magenta, Silber, Smaragd).
		"branching":
			return Color(0.62, 0.88, 0.25)
		"fork_strike":
			return Color(0.96, 0.5, 0.16)
		"surge":
			return Color(0.9, 0.28, 0.9)
		"ricochet":
			return Color(0.82, 0.85, 0.9)
		"seeking":
			return Color(0.15, 0.8, 0.62)
		# Runen für Flächen und Auren (Etappe 8): Sand, Bronze, Lachs, Karminrosa, Stahlblau.
		"lens":
			return Color(0.98, 0.82, 0.55)
		"expansion":
			return Color(0.66, 0.46, 0.3)
		"lingering":
			return Color(1.0, 0.6, 0.5)
		"pulsing":
			return Color(0.86, 0.1, 0.45)
		"vortex":
			return Color(0.42, 0.55, 0.78)
		# Tausch-Runen (Etappe 9): Blutrot, Himmelscyan, Lavendel, Gold, Frühlingsgrün.
		"blood_magic":
			return Color(0.72, 0.06, 0.14)
		"storm_step":
			return Color(0.35, 0.85, 0.95)
		"cold_precision":
			return Color(0.76, 0.72, 0.96)
		"all_on_crit":
			return Color(1.0, 0.84, 0.22)
		"life_spring":
			return Color(0.55, 0.95, 0.45)
		# Kanal-Runen (PRD Zauber, Auslöser, Runenwörter 4.6): Glutgold und Streulicht-Rosa.
		"focus_beam":
			return Color(1.0, 0.78, 0.35)
		"split_beam":
			return Color(0.98, 0.55, 0.75)
		# Begleiter-Runen (PRD Zauber, Auslöser, Runenwörter 4.6): Rudel-Rost und Opferglut-Rot.
		"pack":
			return Color(0.9, 0.5, 0.42)
		"burnout":
			return Color(1.0, 0.32, 0.18)
		# Fallen- und Geschoss-Runen (PRD Zauber, Auslöser, Runenwörter 4.6): Lunten-Gelb,
		# Sog-Türkis und Zünder-Kupfer.
		"chain_fuse":
			return Color(1.0, 0.72, 0.25)
		"pull":
			return Color(0.4, 0.78, 0.85)
		"delayed_blast":
			return Color(0.88, 0.5, 0.28)
		# Auslösende Runen (PRD Zauber, Auslöser, Runenwörter 5.4): Hall-Flieder, Funken-Gelbgrün und
		# Überladungs-Magenta (die Akzentfarben der Runen).
		"reverb":
			return Color(0.78, 0.7, 1.0)
		"death_spark":
			return Color(0.75, 0.92, 0.35)
		"overcharge":
			return Color(0.96, 0.38, 0.82)
	return Color(0.5, 0.52, 0.58)


static func _equipment(
	item_id: String,
	shape_rows: PackedStringArray,
	color: Color,
	motif: ItemArtEntry.Motif,
	style: ItemArtEntry.Style
) -> ItemArtEntry:
	return ItemArtEntry.create(item_id, shape_rows, color, motif, style, _accent_for(color))


static func _accent_for(color: Color) -> Color:
	if color.is_equal_approx(IRON):
		return IRON_ACCENT
	if color.is_equal_approx(WARLOCK):
		return WARLOCK_ACCENT
	if color.is_equal_approx(DEATHKNIGHT):
		return DEATHKNIGHT_ACCENT
	return COPPER_ACCENT
