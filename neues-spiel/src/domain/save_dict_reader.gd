class_name SaveDictReader
extends RefCounted
## Liest ein untypisiertes Spielstand-Dokument (aus der JSON-Datei) und wandelt es sofort in
## typisierte Klassen um: die Lese-Richtung der Dictionary-Grenze (`SaveData.from_dict`, die
## Schreib-Richtung ist `SaveData.to_dict`). Geprüft werden hier nur Dinge, die kein `GameContent`
## brauchen:   - die Schema-Version (UNKNOWN_SAVE_SCHEMA_VERSION),
##   - die Form: jedes Feld ist da, kein unbekanntes Feld, richtiger Typ, ganze Zahlen
##     (SAVE_INVALID_STRUCTURE). Godots JSON kennt nur `float`; eine ganze Zahl wie 3.0 gilt als 3,
##   - Wertebereiche: Level ab 1 und XP ab 0 (SAVE_INVALID_SKILL), Zähler ab 0
##     (SAVE_INVALID_ACCOUNT_STATS, SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT), Boss-Siege höchstens so
##     viele wie Versuche, eine Bestzeit nur mit Sieg und größer als 0 (SAVE_INVALID_BOSS_RECORDS).
## Vorher hebt `SaveMigration` ein Dokument der Version 1 auf die aktuelle Version.
## Was Items, Skill-Obergrenzen, Upgrades und Instanz-IDs betrifft, prüft `SaveContentCheck`.
##
## Der Leser merkt sich den ersten Fehler in der Reihenfolge des Dokuments und liest danach mit
## Ersatzwerten weiter, damit die `create`-Funktionen der Klassen nie einen ungültigen Wert
## bekommen; mit einem Fehler wird das Ergebnis verworfen.

const _DOCUMENT_KEYS: Array[String] = [
	SaveData.KEY_SKILLS,
	SaveData.KEY_ACTIVE_GRID,
	SaveData.KEY_STORAGE_GRID,
	SaveData.KEY_BAG_CONTENTS,
	SaveData.KEY_NEXT_STACK_NUMBER,
	SaveData.KEY_ACCOUNT_STATS,
	SaveData.KEY_ITEM_UPGRADES,
	SaveData.KEY_BOSS_RECORDS,
	SaveData.KEY_BOSS_LOOT_CLAIM_COUNT,
	SaveData.KEY_DUNGEON_PROGRESS,
	SaveData.KEY_ITEM_QUALITIES,
	SaveData.KEY_ITEM_ARTWORK_EFFECTS,
	SaveData.KEY_QUALITY_PITY,
	SaveData.KEY_ABILITY_MASTERY,
	SaveData.KEY_META_PROGRESSION,
]
const _SKILL_KEYS: Array[String] = ["level", "xp"]
const _ACCOUNT_STATS_KEYS: Array[String] = [
	"equipment_crafted_count",
	"total_damage_dealt",
	"dungeon_kill_count",
	"dungeon_best_survival_ms",
	"dungeon_best_kills",
	"play_time_ms",
	"dungeon_run_count",
	"treasure_goblins_seen",
	"treasure_goblins_killed",
	"treasure_goblins_escaped",
]
const _GRID_ENTRY_KEYS: Array[String] = [
	"instance_id", "item_id", "column", "row", "rotation_quarter_turns", "mirrored", "count"
]
const _DUNGEON_PROGRESS_KEYS: Array[String] = ["highest_cleared_tier", "last_selected_tier"]
const _ABILITY_MASTERY_KEYS: Array[String] = ["total_kills", "chosen_option_index"]
const _META_PROGRESSION_KEYS: Array[String] = [
	"total_kill_count",
	"passive_nodes",
	"loot_pity",
	"first_iron_found",
	"consumables",
	"first_consumable_found",
	"relics",
	"frame_types",
	"item_refinements",
	"economy",
	"found_items",
	"staff_runes",
	"corrupted_runes",
	"vocation",
	"passive_specializations",
	"known_rune_words",
]
const _BOSS_RECORD_KEYS: Array[String] = [
	"attempts",
	"wins",
	"best_time_ms",
	"best_time_at_unix",
	"best_time_build",
	"highest_cleared_tier"
]

## Die größte Ganzzahl, die ein Fließkommawert noch genau darstellt (2 hoch 53).
const _MAX_EXACT_INTEGER: float = 9007199254740992.0

## Der erste Fehler, der beim Lesen auftrat; null, solange alles gut war.
var _failure: Outcome = null


## Liest das Dokument. Erfolg ist ein `LoadedSave`, sonst ein `Outcome.failure()` mit dem Code des
## ersten Fehlers.
static func read(raw_data: Variant) -> Outcome:
	var reader := SaveDictReader.new()
	return reader._read_document(raw_data)


func _read_document(raw_data: Variant) -> Outcome:
	if typeof(raw_data) != TYPE_DICTIONARY:
		return Outcome.failure(ErrorCodes.SAVE_INVALID_STRUCTURE, "Der Spielstand ist kein Objekt.")
	var document: Dictionary = SaveMigration.upgrade(raw_data)

	var version_check := _check_schema_version(document)
	if not version_check.is_ok:
		return version_check

	var expected_keys: Array[String] = [SaveData.KEY_SCHEMA_VERSION]
	expected_keys.append_array(_DOCUMENT_KEYS)
	var is_migrated := document.has(SaveData.KEY_LEGACY_INVENTORY)
	if is_migrated:
		expected_keys.append(SaveData.KEY_LEGACY_INVENTORY)
	var needs_stations := document.has(SaveData.KEY_ADD_STARTER_STATIONS)
	if needs_stations:
		expected_keys.append(SaveData.KEY_ADD_STARTER_STATIONS)
	if not _has_exactly_keys(document, "Spielstand", expected_keys):
		return _failure

	var save_data := SaveData.create(
		_read_skills(document[SaveData.KEY_SKILLS], SaveData.KEY_SKILLS),
		_read_holdings(document),
		_read_account_stats(document[SaveData.KEY_ACCOUNT_STATS], SaveData.KEY_ACCOUNT_STATS),
		_read_int_map(document[SaveData.KEY_ITEM_UPGRADES], SaveData.KEY_ITEM_UPGRADES),
		_read_boss_records(document[SaveData.KEY_BOSS_RECORDS], SaveData.KEY_BOSS_RECORDS),
		_read_claim_count(document[SaveData.KEY_BOSS_LOOT_CLAIM_COUNT]),
		_read_dungeon_progress(
			document[SaveData.KEY_DUNGEON_PROGRESS], SaveData.KEY_DUNGEON_PROGRESS
		),
		_read_int_map(document[SaveData.KEY_ITEM_QUALITIES], SaveData.KEY_ITEM_QUALITIES),
		_read_string_map(
			document[SaveData.KEY_ITEM_ARTWORK_EFFECTS], SaveData.KEY_ITEM_ARTWORK_EFFECTS
		),
		_read_quality_pity(document[SaveData.KEY_QUALITY_PITY], SaveData.KEY_QUALITY_PITY),
		_read_ability_mastery(document[SaveData.KEY_ABILITY_MASTERY], SaveData.KEY_ABILITY_MASTERY),
		_read_meta_progression(
			document[SaveData.KEY_META_PROGRESSION], SaveData.KEY_META_PROGRESSION
		)
	)
	var legacy_inventory: Dictionary[String, int] = {}
	if is_migrated:
		legacy_inventory = _read_int_map(
			document[SaveData.KEY_LEGACY_INVENTORY], SaveData.KEY_LEGACY_INVENTORY
		)
	if _failure != null:
		return _failure
	var loaded_save := LoadedSave.create(save_data)
	loaded_save.is_migrated_from_inventory = is_migrated
	loaded_save.legacy_inventory = legacy_inventory
	loaded_save.needs_starter_stations = needs_stations
	return loaded_save


## Die Version steht im Dokument selbst und wird zuerst geprüft: Ein Dokument einer anderen Version
## hat eine andere Form, der Grund ist die Version.
func _check_schema_version(document: Dictionary) -> Outcome:
	if not document.has(SaveData.KEY_SCHEMA_VERSION):
		return Outcome.failure(
			ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION,
			"Unbekannte Schema-Version: das Feld %s fehlt." % SaveData.KEY_SCHEMA_VERSION
		)
	var version: Variant = document[SaveData.KEY_SCHEMA_VERSION]
	if not _is_whole_number(version) or int(version) != SaveData.SCHEMA_VERSION:
		return Outcome.failure(
			ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION,
			(
				"Unbekannte Schema-Version: %s (erwartet: %d)."
				% [str(version), SaveData.SCHEMA_VERSION]
			)
		)
	return Outcome.success()


func _read_skills(raw: Variant, label: String) -> SkillSet:
	var skills := SkillSet.create_initial()
	var document := _as_dictionary(raw, label)
	var skill_keys: Array[String] = []
	for skill_type: Skills.SkillType in Skills.SkillType.values():
		skill_keys.append(SaveData.get_skill_key(skill_type))
	if not _has_exactly_keys(document, label, skill_keys):
		return skills

	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var skill_key := SaveData.get_skill_key(skill_type)
		var progress := _read_skill_progress(document[skill_key], "%s.%s" % [label, skill_key])
		skills = skills.with_progress(skill_type, progress)
	return skills


func _read_skill_progress(raw: Variant, label: String) -> SkillProgress:
	var document := _as_dictionary(raw, label)
	if not _has_exactly_keys(document, label, _SKILL_KEYS):
		return SkillProgress.create_initial()

	var level := _read_int(document["level"], "%s.level" % label)
	var xp := _read_int(document["xp"], "%s.xp" % label)
	var is_valid := _require(
		level >= 1 and xp >= 0,
		ErrorCodes.SAVE_INVALID_SKILL,
		(
			"%s: Level muss mindestens 1 und XP dürfen nicht negativ sein (Level %d, XP %d)."
			% [label, level, xp]
		)
	)
	if not is_valid:
		return SkillProgress.create_initial()
	return SkillProgress.create(level, xp)


func _read_account_stats(raw: Variant, label: String) -> AccountStats:
	var document := _as_dictionary(raw, label)
	if not _has_exactly_keys(document, label, _ACCOUNT_STATS_KEYS):
		return AccountStats.create_empty()

	var crafted_count := _read_int(
		document["equipment_crafted_count"], "%s.equipment_crafted_count" % label
	)
	var damage_dealt := _read_number(
		document["total_damage_dealt"], "%s.total_damage_dealt" % label
	)
	var kill_count := _read_int(document["dungeon_kill_count"], "%s.dungeon_kill_count" % label)
	var best_survival_ms := _read_int(
		document["dungeon_best_survival_ms"], "%s.dungeon_best_survival_ms" % label
	)
	var best_kills := _read_int(document["dungeon_best_kills"], "%s.dungeon_best_kills" % label)
	var play_time_ms := _read_int(document["play_time_ms"], "%s.play_time_ms" % label)
	var code := ErrorCodes.SAVE_INVALID_ACCOUNT_STATS
	var is_valid := (
		_require(
			crafted_count >= 0,
			code,
			"%s.equipment_crafted_count: muss eine ganze Zahl ab 0 sein." % label
		)
		and _require(
			is_finite(damage_dealt) and damage_dealt >= 0.0,
			code,
			"%s.total_damage_dealt: muss eine endliche Zahl ab 0 sein." % label
		)
		and _require(
			kill_count >= 0, code, "%s.dungeon_kill_count: muss eine ganze Zahl ab 0 sein." % label
		)
		and _require(
			best_survival_ms >= 0,
			code,
			"%s.dungeon_best_survival_ms: muss eine ganze Zahl ab 0 sein." % label
		)
		and _require(
			best_kills >= 0, code, "%s.dungeon_best_kills: muss eine ganze Zahl ab 0 sein." % label
		)
		and _require(
			play_time_ms >= 0, code, "%s.play_time_ms: muss eine ganze Zahl ab 0 sein." % label
		)
	)
	if not is_valid:
		return AccountStats.create_empty()
	var run_count := _read_count(document, "dungeon_run_count", label)
	var goblins := TreasureGoblinStats.create(
		_read_count(document, "treasure_goblins_seen", label),
		_read_count(document, "treasure_goblins_killed", label),
		_read_count(document, "treasure_goblins_escaped", label)
	)
	return AccountStats.create(
		crafted_count,
		damage_dealt,
		kill_count,
		best_survival_ms,
		best_kills,
		play_time_ms,
		run_count,
		goblins
	)


## Ein Zähler der Account-Stats: ganze Zahl ab 0 (SAVE_INVALID_ACCOUNT_STATS sonst, dann 0).
func _read_count(document: Dictionary, key: String, label: String) -> int:
	var count := _read_int(document[key], "%s.%s" % [label, key])
	if not _require(
		count >= 0,
		ErrorCodes.SAVE_INVALID_ACCOUNT_STATS,
		"%s.%s: muss eine ganze Zahl ab 0 sein." % [label, key]
	):
		return 0
	return count


func _read_dungeon_progress(
	raw: Variant, label: String
) -> Dictionary[String, DungeonProgressEntry]:
	var progress: Dictionary[String, DungeonProgressEntry] = {}
	var document := _as_dictionary(raw, label)
	for dungeon_key: Variant in document:
		if typeof(dungeon_key) != TYPE_STRING or (dungeon_key as String).is_empty():
			_fail_structure("%s: eine dungeon_id ist kein Text oder leer." % label)
			continue
		var dungeon_id: String = dungeon_key
		var entry_label := "%s.%s" % [label, dungeon_id]
		var entry_document := _as_dictionary(document[dungeon_id], entry_label)
		if not _has_exactly_keys(entry_document, entry_label, _DUNGEON_PROGRESS_KEYS):
			continue
		var cleared_tier := _read_int(
			entry_document["highest_cleared_tier"], "%s.highest_cleared_tier" % entry_label
		)
		var selected_tier := _read_int(
			entry_document["last_selected_tier"], "%s.last_selected_tier" % entry_label
		)
		var is_valid := _require(
			cleared_tier >= 0 and selected_tier >= 1,
			ErrorCodes.SAVE_INVALID_DUNGEON_PROGRESS,
			(
				"%s: Die höchste geschaffte Stufe ist mindestens 0 und die gewählte mindestens 1 (%d, %d)."
				% [entry_label, cleared_tier, selected_tier]
			)
		)
		if is_valid:
			progress[dungeon_id] = DungeonProgressEntry.create(cleared_tier, selected_tier)
	return progress


## Der Fortschritt der Talentbäume: je Fähigkeit Kills ab 0 und je Rang ein Index ab -1 (-1 = nicht
## gewählt) (SAVE_INVALID_ABILITY_MASTERY). Ob ein Index zum Baum passt, prüft niemand: Eine
## ungültige Wahl wirkt nicht (`MasteryCalc`), der Spieler wählt neu.
func _read_ability_mastery(
	raw: Variant, label: String
) -> Dictionary[StringName, AbilityMasteryProgress]:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {}
	var document := _as_dictionary(raw, label)
	for ability_key: Variant in document:
		if typeof(ability_key) != TYPE_STRING or (ability_key as String).is_empty():
			_fail_structure("%s: eine Fähigkeit ist kein Text oder leer." % label)
			continue
		var ability_id: String = ability_key
		var entry_label := "%s.%s" % [label, ability_id]
		var entry_document := _as_dictionary(document[ability_id], entry_label)
		if not _has_exactly_keys(entry_document, entry_label, _ABILITY_MASTERY_KEYS):
			continue
		var kills := _read_int(entry_document["total_kills"], "%s.total_kills" % entry_label)
		var chosen := _read_int_list(
			entry_document["chosen_option_index"], "%s.chosen_option_index" % entry_label
		)
		var is_valid := (
			_require(
				kills >= 0,
				ErrorCodes.SAVE_INVALID_ABILITY_MASTERY,
				"%s.total_kills: muss eine ganze Zahl ab 0 sein (ist %d)." % [entry_label, kills]
			)
			and _require(
				chosen.min() == null or chosen.min() >= AbilityMasteryProgress.NOT_CHOSEN,
				ErrorCodes.SAVE_INVALID_ABILITY_MASTERY,
				"%s.chosen_option_index: jeder Eintrag muss ab -1 sein." % entry_label
			)
		)
		if is_valid:
			mastery[StringName(ability_id)] = AbilityMasteryProgress.create(
				StringName(ability_id), kills, chosen
			)
	return mastery


## Gesamt-Kills, vergebene Knoten des Passivbaums, Zähler des Pech-Ausgleichs und der Merker des
## ersten Eisenerzes (SAVE_INVALID_META_PROGRESSION bei negativen Kills, einem Knoten, der kein
## Text ist, oder einem negativen Zähler).
func _read_meta_progression(raw: Variant, label: String) -> MetaProgressionState:
	var document := _as_dictionary(raw, label)
	if not _has_exactly_keys(document, label, _META_PROGRESSION_KEYS):
		return MetaProgressionState.create_empty()
	var kills := _read_int(document["total_kill_count"], "%s.total_kill_count" % label)
	if not _require(
		kills >= 0,
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"%s.total_kill_count: muss eine ganze Zahl ab 0 sein (ist %d)." % [label, kills]
	):
		return MetaProgressionState.create_empty()
	var meta := MetaProgressionState.create(
		kills,
		_read_passive_nodes(document["passive_nodes"], "%s.passive_nodes" % label),
		_read_loot_pity(document["loot_pity"], "%s.loot_pity" % label),
		_read_bool(document["first_iron_found"], "%s.first_iron_found" % label),
		_read_loot_pity(document["consumables"], "%s.consumables" % label),
		_read_bool(document["first_consumable_found"], "%s.first_consumable_found" % label),
		_read_relics(document["relics"], "%s.relics" % label),
		_read_string_map(document["frame_types"], "%s.frame_types" % label),
		_read_item_refinements(document["item_refinements"], "%s.item_refinements" % label),
		_read_economy(document["economy"], "%s.economy" % label)
	)
	var staff_runes := StaffRunes.from_dict(document["staff_runes"])
	_require(
		staff_runes != null,
		ErrorCodes.SAVE_INVALID_STAFF_RUNES,
		"%s.staff_runes: je Stab eine Fertigkeits-Rune und eine Liste von Plätzen erwartet." % label
	)
	var corrupted_runes := CorruptedRunes.from_dict(document["corrupted_runes"])
	_require(
		corrupted_runes != null,
		ErrorCodes.SAVE_INVALID_CORRUPTED_RUNES,
		(
			"%s.corrupted_runes: je Stück Rune, Stufe, Bonus und Element und ein Zähler erwartet."
			% label
		)
	)
	var vocation := VocationState.from_dict(document["vocation"])
	_require(
		vocation != null,
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"%s.vocation: eine Berufung (Text) und eine Liste von Knoten (Texte) erwartet." % label
	)
	return (
		meta
		. with_found_items(_read_passive_nodes(document["found_items"], "%s.found_items" % label))
		. with_staff_runes(staff_runes if staff_runes != null else StaffRunes.create_empty())
		. with_corrupted_runes(
			corrupted_runes if corrupted_runes != null else CorruptedRunes.create_empty()
		)
		. with_vocation(vocation if vocation != null else VocationState.create_empty())
		. with_passive_specializations(
			_read_string_map(
				document["passive_specializations"], "%s.passive_specializations" % label
			)
		)
		. with_known_rune_words(
			_read_passive_nodes(document["known_rune_words"], "%s.known_rune_words" % label)
		)
	)


## Die Veredelung je Stück (SAVE_INVALID_META_PROGRESSION, wenn ein Eintrag nicht passt).
func _read_item_refinements(raw: Variant, label: String) -> Dictionary[String, ItemRefinement]:
	var refinements: Dictionary[String, ItemRefinement] = {}
	var document := _as_dictionary(raw, label)
	for instance_id: Variant in document:
		var refinement := ItemRefinement.from_dict(document[instance_id])
		if not _require(
			typeof(instance_id) == TYPE_STRING and refinement != null,
			ErrorCodes.SAVE_INVALID_META_PROGRESSION,
			"%s.%s: Werte und Extra-Sockel ab 0 erwartet." % [label, instance_id]
		):
			continue
		refinements[instance_id] = refinement
	return refinements


## Gold und Ausbauten (SAVE_INVALID_META_PROGRESSION, wenn eine Zahl nicht passt).
func _read_economy(raw: Variant, label: String) -> EconomyState:
	var economy := EconomyState.from_dict(raw)
	_require(
		economy != null,
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"%s: Gold und Ausbaustufen müssen ganze Zahlen ab 0 sein." % label
	)
	return economy if economy != null else EconomyState.create_empty()


## Die Relikte (SAVE_INVALID_RELICS, wenn Schlüssel, Typen oder Würfe nicht passen).
func _read_relics(raw: Variant, label: String) -> RelicHoldings:
	var relics := RelicHoldings.from_dict(raw)
	_require(
		relics != null,
		ErrorCodes.SAVE_INVALID_RELICS,
		"%s: Würfe von 0 bis 1, Listen geprägter Relikte und ein Zähler ab 0 erwartet." % label
	)
	return relics if relics != null else RelicHoldings.create_empty()


## Die Zähler des Pech-Ausgleichs: Schlüssel -> ganze Zahl ab 0 (SAVE_INVALID_META_PROGRESSION
## sonst). Ob es die Regeln gibt, prüft `PityState` (eine geänderte `pity_rules.tres` soll keinen
## Spielstand unlesbar machen).
func _read_loot_pity(raw: Variant, label: String) -> Dictionary[String, int]:
	var misses := _read_int_map(raw, label)
	for rule_key in misses:
		_require(
			misses[rule_key] >= 0,
			ErrorCodes.SAVE_INVALID_META_PROGRESSION,
			"%s.%s: muss eine ganze Zahl ab 0 sein (ist %d)." % [label, rule_key, misses[rule_key]]
		)
	return misses


## Die vergebenen Knoten des Passivbaums: eine Liste von Texten (SAVE_INVALID_META_PROGRESSION
## sonst). Ob es die Knoten gibt, prüft der `GameState` (ein geänderter Baum soll keinen Spielstand
## unlesbar machen).
func _read_passive_nodes(raw: Variant, label: String) -> PackedStringArray:
	var node_ids := PackedStringArray()
	if typeof(raw) != TYPE_ARRAY:
		_fail_structure("%s: keine Liste." % label)
		return node_ids
	for entry: Variant in raw:
		if not _require(
			typeof(entry) == TYPE_STRING,
			ErrorCodes.SAVE_INVALID_META_PROGRESSION,
			"%s: jeder Eintrag ist ein Text (ist %s)." % [label, entry]
		):
			return PackedStringArray()
		node_ids.append(entry)
	return node_ids


## Eine Liste ganzer Zahlen oder, mit Fehler, eine leere.
func _read_int_list(raw: Variant, label: String) -> Array[int]:
	var numbers: Array[int] = []
	if typeof(raw) != TYPE_ARRAY:
		_fail_structure("%s: keine Liste." % label)
		return numbers
	for list_index in (raw as Array).size():
		numbers.append(_read_int(raw[list_index], "%s[%d]" % [label, list_index]))
	return numbers


func _read_boss_records(raw: Variant, label: String) -> Dictionary[String, BossRecord]:
	var records: Dictionary[String, BossRecord] = {}
	var document := _as_dictionary(raw, label)
	for boss_key: Variant in document:
		if typeof(boss_key) != TYPE_STRING or (boss_key as String).is_empty():
			_fail_structure("%s: eine boss_id ist kein Text oder leer." % label)
			continue
		var boss_id: String = boss_key
		var record_label := "%s.%s" % [label, boss_id]
		var record_document := _as_dictionary(document[boss_id], record_label)
		if not _has_exactly_keys(record_document, record_label, _BOSS_RECORD_KEYS):
			continue

		var attempts := _read_int(record_document["attempts"], "%s.attempts" % record_label)
		var wins := _read_int(record_document["wins"], "%s.wins" % record_label)
		var best_time_ms := _read_int(
			record_document["best_time_ms"], "%s.best_time_ms" % record_label
		)
		var best_time_at_unix := _read_int(
			record_document["best_time_at_unix"], "%s.best_time_at_unix" % record_label
		)
		var best_time_build := _read_text_or_empty(
			record_document["best_time_build"], "%s.best_time_build" % record_label
		)
		var cleared_tier := _read_int(
			record_document["highest_cleared_tier"], "%s.highest_cleared_tier" % record_label
		)
		var code := ErrorCodes.SAVE_INVALID_BOSS_RECORDS
		var is_valid := (
			_require(
				wins >= 0 and attempts >= wins,
				code,
				(
					"%s: Siege (%d) dürfen nicht negativ und nicht mehr als Versuche (%d) sein."
					% [record_label, wins, attempts]
				)
			)
			and _require(
				best_time_ms == BossRecord.NO_BEST_TIME_MS or (best_time_ms > 0 and wins > 0),
				code,
				(
					"%s.best_time_ms: muss -1 sein oder größer als 0 mit mindestens einem Sieg (ist %d, Siege %d)."
					% [record_label, best_time_ms, wins]
				)
			)
			and _require(
				best_time_at_unix >= 0,
				code,
				"%s.best_time_at_unix: darf nicht negativ sein." % record_label
			)
			and _require(
				cleared_tier == 0 or (cleared_tier > 0 and wins > 0),
				code,
				(
					"%s.highest_cleared_tier: muss 0 sein oder größer als 0 mit einem Sieg (ist %d)."
					% [record_label, cleared_tier]
				)
			)
		)
		if is_valid:
			records[boss_id] = BossRecord.create(
				attempts, wins, best_time_ms, best_time_at_unix, best_time_build, cleared_tier
			)
	return records


## Aktives Raster, Lager, Taschen-Inhalte und der Zähler der Stapel-IDs.
func _read_holdings(document: Dictionary) -> ItemHoldings:
	var next_stack := _read_int(
		document[SaveData.KEY_NEXT_STACK_NUMBER], SaveData.KEY_NEXT_STACK_NUMBER
	)
	if not _require(
		next_stack >= 0,
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"%s: darf nicht negativ sein (ist %d)." % [SaveData.KEY_NEXT_STACK_NUMBER, next_stack]
	):
		next_stack = 0
	return ItemHoldings.create(
		_read_grid(document[SaveData.KEY_ACTIVE_GRID], SaveData.KEY_ACTIVE_GRID),
		_read_grid(document[SaveData.KEY_STORAGE_GRID], SaveData.KEY_STORAGE_GRID),
		_read_bag_contents(document[SaveData.KEY_BAG_CONTENTS], SaveData.KEY_BAG_CONTENTS),
		next_stack
	)


func _read_bag_contents(raw: Variant, label: String) -> Dictionary[String, BagContents]:
	var contents_by_bag_id: Dictionary[String, BagContents] = {}
	var document := _as_dictionary(raw, label)
	for key: Variant in document:
		if typeof(key) != TYPE_STRING or (key as String).is_empty():
			_fail_structure("%s: eine Instanz-ID ist kein Text oder leer." % label)
			continue
		var bag_id: String = key
		var bag_entries := _read_grid(document[bag_id], "%s.%s" % [label, bag_id])
		if not _require(
			not bag_entries.is_empty(),
			ErrorCodes.SAVE_INVALID_STRUCTURE,
			"%s.%s: eine leere Tasche hat keinen Eintrag." % [label, bag_id]
		):
			continue
		contents_by_bag_id[bag_id] = BagContents.create(bag_id, bag_entries)
	return contents_by_bag_id


func _read_claim_count(raw: Variant) -> int:
	var claim_count := _read_int(raw, SaveData.KEY_BOSS_LOOT_CLAIM_COUNT)
	var is_valid := _require(
		claim_count >= 0,
		ErrorCodes.SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT,
		"%s: darf nicht negativ sein (ist %d)." % [SaveData.KEY_BOSS_LOOT_CLAIM_COUNT, claim_count]
	)
	return claim_count if is_valid else 0


func _read_grid(raw: Variant, label: String) -> Array[GridItemEntry]:
	var grid_entries: Array[GridItemEntry] = []
	if typeof(raw) != TYPE_ARRAY:
		_fail_structure("%s: keine Liste." % label)
		return grid_entries

	var raw_entries: Array = raw
	for entry_index in raw_entries.size():
		grid_entries.append(
			_read_grid_entry(raw_entries[entry_index], "%s[%d]" % [label, entry_index])
		)
	return grid_entries


func _read_grid_entry(raw: Variant, label: String) -> GridItemEntry:
	var document := _as_dictionary(raw, label)
	if not _has_exactly_keys(document, label, _GRID_ENTRY_KEYS):
		return _placeholder_entry()

	var instance_id := _read_text(document["instance_id"], "%s.instance_id" % label)
	var item_id := _read_text(document["item_id"], "%s.item_id" % label)
	var column := _read_int(document["column"], "%s.column" % label)
	var row := _read_int(document["row"], "%s.row" % label)
	var rotation := _read_int(
		document["rotation_quarter_turns"], "%s.rotation_quarter_turns" % label
	)
	var is_valid := _require(
		rotation >= 0 and rotation <= 3,
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"%s.rotation_quarter_turns: muss 0 bis 3 sein (ist %d)." % [label, rotation]
	)
	var is_mirrored := _read_bool(document["mirrored"], "%s.mirrored" % label)
	var stack_count := _read_int(document["count"], "%s.count" % label)
	is_valid = (
		is_valid
		and _require(
			stack_count >= 1,
			ErrorCodes.SAVE_INVALID_STACK_COUNT,
			"%s.count: muss mindestens 1 sein (ist %d)." % [label, stack_count]
		)
	)
	if not is_valid:
		return _placeholder_entry()
	return GridItemEntry.create(
		instance_id, item_id, column, row, rotation, is_mirrored, stack_count
	)


## Texte (Item-IDs) als Schlüssel mit ganzen Zahlen als Werten (Inventar, Upgrade-Stufen).
func _read_int_map(raw: Variant, label: String) -> Dictionary[String, int]:
	var quantities: Dictionary[String, int] = {}
	var document := _as_dictionary(raw, label)
	for key: Variant in document:
		if typeof(key) != TYPE_STRING or (key as String).is_empty():
			_fail_structure("%s: ein Schlüssel ist kein Text oder leer." % label)
			continue
		var item_id: String = key
		quantities[item_id] = _read_int(document[item_id], "%s.%s" % [label, item_id])
	return quantities


func _read_string_map(raw: Variant, label: String) -> Dictionary[String, String]:
	var texts: Dictionary[String, String] = {}
	var document := _as_dictionary(raw, label)
	for key: Variant in document:
		if typeof(key) != TYPE_STRING or (key as String).is_empty():
			_fail_structure("%s: ein Schlüssel ist kein Text oder leer." % label)
			continue
		var text_key: String = key
		if typeof(document[text_key]) != TYPE_STRING:
			_fail_structure("%s.%s: kein Text." % [label, text_key])
			continue
		texts[text_key] = document[text_key]
	return texts


## Der Mitleids-Zähler je Beruf: bekannte Berufe, ganze Zahlen ab 0 (SAVE_INVALID_QUALITY_PITY).
func _read_quality_pity(raw: Variant, label: String) -> Dictionary[Skills.SkillType, int]:
	var pity_counters: Dictionary[Skills.SkillType, int] = {}
	var document := _as_dictionary(raw, label)
	for key: Variant in document:
		var skill_type: Variant = _find_skill_type(key)
		if skill_type == null:
			_fail(
				ErrorCodes.SAVE_INVALID_QUALITY_PITY,
				"%s: unbekannter Beruf %s." % [label, str(key)]
			)
			continue
		var counter := _read_int(document[key], "%s.%s" % [label, str(key)])
		if not _require(
			counter >= 0,
			ErrorCodes.SAVE_INVALID_QUALITY_PITY,
			"%s.%s: der Zähler darf nicht negativ sein (ist %d)." % [label, str(key), counter]
		):
			continue
		pity_counters[skill_type as Skills.SkillType] = counter
	return pity_counters


## Der Beruf zu einem Schlüssel des Dokuments ("jewelcrafting"); null, wenn es ihn nicht gibt.
func _find_skill_type(key: Variant) -> Variant:
	for skill_type: Skills.SkillType in Skills.SkillType.values():
		if typeof(key) == TYPE_STRING and SaveData.get_skill_key(skill_type) == key:
			return skill_type
	return null


func _read_int(raw: Variant, label: String) -> int:
	if not _is_whole_number(raw):
		_fail_structure("%s: keine ganze Zahl." % label)
		return 0
	return int(raw)


func _read_bool(raw: Variant, label: String) -> bool:
	if typeof(raw) != TYPE_BOOL:
		_fail_structure("%s: kein Wahrheitswert." % label)
		return false
	return raw


func _read_number(raw: Variant, label: String) -> float:
	if typeof(raw) != TYPE_INT and typeof(raw) != TYPE_FLOAT:
		_fail_structure("%s: keine Zahl." % label)
		return 0.0
	return float(raw)


func _read_text(raw: Variant, label: String) -> String:
	if typeof(raw) != TYPE_STRING or (raw as String).is_empty():
		_fail_structure("%s: kein Text oder leer." % label)
		return "invalid"
	return raw


## Ein Text, auch ein leerer (die Version einer fehlenden Bestzeit).
func _read_text_or_empty(raw: Variant, label: String) -> String:
	if typeof(raw) != TYPE_STRING:
		_fail_structure("%s: kein Text." % label)
		return ""
	return raw


## Ein Dictionary oder, mit Fehler, ein leeres.
func _as_dictionary(raw: Variant, label: String) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		_fail_structure("%s: kein Objekt." % label)
		return {}
	var document: Dictionary = raw
	return document


## Hat das Dictionary genau diese Felder? Meldet jedes fehlende und jedes unbekannte (ein Feld aus
## einem anderen Schema würde beim nächsten Speichern still verschwinden).
func _has_exactly_keys(document: Dictionary, label: String, expected_keys: Array[String]) -> bool:
	var has_expected_keys := true
	for key: Variant in document:
		if typeof(key) != TYPE_STRING or not expected_keys.has(key):
			_fail_structure('%s: unbekanntes Feld "%s".' % [label, str(key)])
			has_expected_keys = false
	for expected_key in expected_keys:
		if not document.has(expected_key):
			_fail_structure('%s: das Feld "%s" fehlt.' % [label, expected_key])
			has_expected_keys = false
	return has_expected_keys


## Ganze Zahl? JSON liefert auch ganze Zahlen als `float`.
func _is_whole_number(raw: Variant) -> bool:
	var is_whole := false
	match typeof(raw):
		TYPE_INT:
			is_whole = true
		TYPE_FLOAT:
			var number: float = raw
			is_whole = (
				is_finite(number)
				and number == floorf(number)
				and absf(number) <= _MAX_EXACT_INTEGER
			)
	return is_whole


## Gilt die Bedingung? Wenn nicht, wird der Fehler gemerkt (der erste bleibt).
func _require(condition: bool, error_code: String, message: String) -> bool:
	if not condition:
		_fail(error_code, message)
	return condition


func _fail_structure(message: String) -> void:
	_fail(ErrorCodes.SAVE_INVALID_STRUCTURE, message)


func _fail(error_code: String, message: String) -> void:
	if _failure == null:
		_failure = Outcome.failure(error_code, message)


## Ersatz für einen unlesbaren Eintrag: Das Ergebnis wird mit dem Fehler verworfen.
func _placeholder_entry() -> GridItemEntry:
	return GridItemEntry.create("invalid", "invalid", 0, 0, 0)
