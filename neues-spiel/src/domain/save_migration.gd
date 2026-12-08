class_name SaveMigration
extends RefCounted
## Hebt ein älteres Spielstand-Dokument auf die aktuelle Schema-Version (`SaveData.SCHEMA_VERSION`),
## bevor `SaveDictReader` es liest. Die Kette von Version 1 bis 34 wurde am 06.12.2026 entfernt,
## weil alle Spielstände zurückgesetzt wurden (PRD Item-Affixe 6.4): Ein Dokument vor Version 35
## bleibt unverändert und wird vom Leser abgelehnt (`SaveDictReader._check_schema_version`,
## UNKNOWN_SAVE_SCHEMA_VERSION).
##
## Seit Version 35 gibt es wieder Stufen: Eine neue Version ist eine neue Stufe in `upgrade`, die
## `n` auf `n + 1` hebt, an einer Kopie des Dokuments (das übergebene bleibt unverändert). Die
## Stufen laufen nacheinander: Version 35 geht über 36, 37 und 38 auf 39.

## Die älteste Version, die sich noch anheben lässt.
const OLDEST_UPGRADABLE_VERSION: int = 35
## Version 36 (PRD Item-Affixe 4.6): `meta_progression.gear` ist nicht mehr nur die Liste der
## Stücke, sondern hält sie unter `pieces`, dazu wartende Funde, den Zähler der Instanz-IDs und die
## Zahl der gefundenen Start-Teile.
const VERSION_GEAR_STORE: int = 36
## Version 37 (PRD Item-Affixe 5): Verbessern, Veredeln, die Level der Stationen und das
## Qualitäts-Mitleid beim Herstellen sind entfallen; ihre Felder stehen nicht mehr im Dokument.
const VERSION_WITHOUT_UPGRADES: int = 37
## Version 38 (PRD Item-Umschmieden 6.3): Jedes Stück (`ItemAffixes`) speichert, ob es verderbt ist.
const VERSION_CORRUPTED_GEAR: int = 38
## Version 39 (PRD Karten, Builds und Entwicklungen 10.5): `account_stats` hat die Zähler der
## Meilensteine.
const VERSION_MILESTONES: int = 39
## Das Feld, das Version 38 an jedem Stück verlangt.
const CORRUPTED_KEY: String = "corrupted"
## Die Felder, die Version 37 auf oberster Ebene nicht mehr kennt.
const REMOVED_TOP_LEVEL_KEYS: Array[String] = ["skills", "item_upgrades", "quality_pity"]
## Das Feld, das Version 37 in `meta_progression` nicht mehr kennt.
const REMOVED_META_KEY: String = "item_refinements"


## Das Dokument auf der aktuellen Version; ohne passende Stufe dasselbe Dokument, unverändert.
static func upgrade(raw_data: Dictionary) -> Dictionary:
	var document := raw_data
	if _read_version(document) == VERSION_GEAR_STORE - 1:
		document = _wrap_gear_store(document)
	if _read_version(document) == VERSION_WITHOUT_UPGRADES - 1:
		document = _drop_removed_systems(document)
	if _read_version(document) == VERSION_CORRUPTED_GEAR - 1:
		document = _mark_gear_uncorrupted(document)
	if _read_version(document) == VERSION_MILESTONES - 1:
		document = _add_milestones(document)
	return document


static func _read_version(document: Dictionary) -> int:
	var version: Variant = document.get(SaveData.KEY_SCHEMA_VERSION, -1)
	if typeof(version) not in [TYPE_INT, TYPE_FLOAT] or float(version) != floorf(float(version)):
		return -1
	return int(version)


## 35 → 36: Die Stücke ziehen unter `pieces`; nichts wartet, kein Fund hat eine Nummer, kein
## Start-Teil ist gefunden. Ein Dokument ohne lesbares `gear` bekommt nur die neue Version, den
## Rest meldet der Leser.
static func _wrap_gear_store(raw_data: Dictionary) -> Dictionary:
	var document := raw_data.duplicate(true)
	document[SaveData.KEY_SCHEMA_VERSION] = VERSION_GEAR_STORE
	var meta: Variant = document.get("meta_progression")
	if (
		typeof(meta) != TYPE_DICTIONARY
		or typeof((meta as Dictionary).get("gear")) != TYPE_DICTIONARY
	):
		return document
	(meta as Dictionary)["gear"] = {
		"pieces": (meta as Dictionary)["gear"],
		"pending": [],
		"next_number": 0,
		"starter_granted": 0,
	}
	return document


## 36 → 37: Die Felder der entfallenen Systeme verschwinden; ein Dokument, dem eines schon fehlt,
## bekommt nur die neue Version.
static func _drop_removed_systems(raw_data: Dictionary) -> Dictionary:
	var document := raw_data.duplicate(true)
	document[SaveData.KEY_SCHEMA_VERSION] = VERSION_WITHOUT_UPGRADES
	for removed_key in REMOVED_TOP_LEVEL_KEYS:
		document.erase(removed_key)
	var meta: Variant = document.get("meta_progression")
	if typeof(meta) == TYPE_DICTIONARY:
		(meta as Dictionary).erase(REMOVED_META_KEY)
	return document


## 37 → 38: Jedes Stück im Lager der Ausrüstung und jeder wartende Fund mit Werten ist nicht
## verderbt (Teil 1 kannte kein Verderben). Was sich nicht lesen lässt, bleibt, wie es ist; den Rest
## meldet der Leser.
static func _mark_gear_uncorrupted(raw_data: Dictionary) -> Dictionary:
	var document := raw_data.duplicate(true)
	document[SaveData.KEY_SCHEMA_VERSION] = VERSION_CORRUPTED_GEAR
	var meta: Variant = document.get("meta_progression")
	if typeof(meta) != TYPE_DICTIONARY:
		return document
	var gear: Variant = (meta as Dictionary).get("gear")
	if typeof(gear) != TYPE_DICTIONARY:
		return document
	var pieces: Variant = (gear as Dictionary).get("pieces")
	if typeof(pieces) == TYPE_DICTIONARY:
		for piece: Variant in (pieces as Dictionary).values():
			_mark_uncorrupted(piece)
	var pending: Variant = (gear as Dictionary).get("pending")
	if typeof(pending) == TYPE_ARRAY:
		for waiting: Variant in pending as Array:
			if typeof(waiting) == TYPE_DICTIONARY:
				_mark_uncorrupted((waiting as Dictionary).get("affixes"))
	return document


## Setzt `corrupted` an einem Stück, das noch keins hat; ein leeres (Fund ohne Werte) bleibt leer.
static func _mark_uncorrupted(piece: Variant) -> void:
	if typeof(piece) != TYPE_DICTIONARY or (piece as Dictionary).is_empty():
		return
	if not (piece as Dictionary).has(CORRUPTED_KEY):
		(piece as Dictionary)[CORRUPTED_KEY] = false


## 38 → 39: Die Zähler der Meilensteine beginnen bei 0. Sind die Account-Stats nicht lesbar oder
## haben sie die Zähler schon, bleiben sie, wie sie sind; den Rest meldet der Leser.
static func _add_milestones(raw_data: Dictionary) -> Dictionary:
	var document := raw_data.duplicate(true)
	document[SaveData.KEY_SCHEMA_VERSION] = VERSION_MILESTONES
	var stats: Variant = document.get(SaveData.KEY_ACCOUNT_STATS)
	if typeof(stats) != TYPE_DICTIONARY or (stats as Dictionary).has(SaveData.KEY_MILESTONES):
		return document
	(stats as Dictionary)[SaveData.KEY_MILESTONES] = {
		"shocked_kills": 0,
		"frozen_kills": 0,
		"crit_hits": 0,
		"waypoint_picks": {},
		"start_spell_runs": {},
		"maxed_option_runs": {},
	}
	return document
