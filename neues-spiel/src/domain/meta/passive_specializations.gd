class_name PassiveSpecializations
extends RefCounted
## Die Regeln der Meisterschaften (PRD Berufungen und Passivbaum 5.4): Jeder Cluster gehört zu einem
## Thema. Ein Thema ist offen, solange mindestens ein großer Knoten (`<cluster>:notable`) des Themas
## vergeben ist; dann lässt sich eine seiner drei Meisterschaften wählen, kostenlos und jederzeit
## neu. Ohne großen Knoten ruht die Wahl: Sie bleibt im Spielstand und wirkt wieder, sobald einer
## vergeben ist. Eine unbekannte Wahl (Thema oder Meisterschaft gibt es nicht mehr) zählt als keine.
## Reine Entscheidung (Regel 5): `plan_choose` liefert die neuen Wahlen oder einen Fehler mit Code.
## `allocated_ids` sind immer die mit dem Start verbundenen Knoten
## (`PassiveAllocation.keep_connected`).

const _NOTABLE_SUFFIX: String = ":notable"


## Ist dieses Thema offen (ein großer Knoten des Themas vergeben)?
static func is_theme_open(
	config: PassiveTreeConfig, allocated_ids: PackedStringArray, theme_id: StringName
) -> bool:
	for cluster in config.clusters:
		if cluster == null or cluster.specialization_theme != theme_id:
			continue
		if allocated_ids.has(String(cluster.id) + _NOTABLE_SUFFIX):
			return true
	return false


## Die offenen Themen in der Reihenfolge der Config.
static func get_open_theme_ids(
	config: PassiveTreeConfig, allocated_ids: PackedStringArray
) -> Array[StringName]:
	var open: Array[StringName] = []
	for theme in config.specialization_themes:
		if theme != null and is_theme_open(config, allocated_ids, theme.id):
			open.append(theme.id)
	return open


## Die vergebenen großen Knoten, deren Thema offen ist, aber noch keine (gültige) Wahl hat: Die
## Baum-Ansicht zeigt an ihnen ein Zeichen (PRD Berufungen und Passivbaum 5.4, Etappe 8).
static func get_pending_notable_ids(
	config: PassiveTreeConfig, allocated_ids: PackedStringArray, choices: Dictionary[String, String]
) -> PackedStringArray:
	var pending := PackedStringArray()
	for cluster in config.clusters:
		if cluster == null or String(cluster.specialization_theme).is_empty():
			continue
		var notable_id := String(cluster.id) + _NOTABLE_SUFFIX
		if not allocated_ids.has(notable_id):
			continue
		if get_chosen_option(config, choices, cluster.specialization_theme) == null:
			pending.append(notable_id)
	return pending


## Die gespeicherte Wahl dieses Themas, auch wenn sie ruht; `null` ohne Wahl oder wenn es sie
## nicht mehr gibt.
static func get_chosen_option(
	config: PassiveTreeConfig, choices: Dictionary[String, String], theme_id: StringName
) -> PassiveSpecializationDef:
	var theme := config.find_specialization_theme(theme_id)
	if theme == null or not choices.has(String(theme_id)):
		return null
	return theme.find_option(StringName(choices[String(theme_id)]))


## Die wirkende Wahl dieses Themas: wie `get_chosen_option`, aber `null`, solange sie ruht.
static func get_active_option(
	config: PassiveTreeConfig,
	allocated_ids: PackedStringArray,
	choices: Dictionary[String, String],
	theme_id: StringName
) -> PassiveSpecializationDef:
	if not is_theme_open(config, allocated_ids, theme_id):
		return null
	return get_chosen_option(config, choices, theme_id)


## Was die wirkenden Meisterschaften geben, in der Reihenfolge der Themen.
static func collect_bonuses(
	config: PassiveTreeConfig, allocated_ids: PackedStringArray, choices: Dictionary[String, String]
) -> Array[PassiveNodeBonus]:
	var bonuses: Array[PassiveNodeBonus] = []
	for theme in config.specialization_themes:
		if theme == null:
			continue
		var option := get_active_option(config, allocated_ids, choices, theme.id)
		if option != null and option.bonus != null:
			bonuses.append(option.bonus)
	return bonuses


## Wählt `option_id` im Thema `theme_id` (ersetzt eine frühere Wahl). Erfolg ist ein
## `PassiveSpecializationPlan`. Fehlschlag, in dieser Reihenfolge geprüft:
## PASSIVE_SPECIALIZATION_UNKNOWN_THEME, PASSIVE_SPECIALIZATION_UNKNOWN_OPTION,
## PASSIVE_SPECIALIZATION_LOCKED (kein großer Knoten des Themas vergeben),
## PASSIVE_SPECIALIZATION_ALREADY_CHOSEN (genau diese ist schon gewählt).
static func plan_choose(
	config: PassiveTreeConfig,
	allocated_ids: PackedStringArray,
	choices: Dictionary[String, String],
	theme_id: StringName,
	option_id: StringName
) -> Outcome:
	var theme := config.find_specialization_theme(theme_id)
	if theme == null:
		return Outcome.failure(
			ErrorCodes.PASSIVE_SPECIALIZATION_UNKNOWN_THEME,
			'Das Thema "%s" gibt es nicht.' % theme_id
		)
	if theme.find_option(option_id) == null:
		return Outcome.failure(
			ErrorCodes.PASSIVE_SPECIALIZATION_UNKNOWN_OPTION,
			'Die Meisterschaft "%s" gibt es im Thema %s nicht.' % [option_id, theme.display_name]
		)
	if not is_theme_open(config, allocated_ids, theme_id):
		return Outcome.failure(
			ErrorCodes.PASSIVE_SPECIALIZATION_LOCKED,
			"Vergib erst einen großen Knoten des Themas %s." % theme.display_name
		)
	if choices.get(String(theme_id), "") == String(option_id):
		return Outcome.failure(
			ErrorCodes.PASSIVE_SPECIALIZATION_ALREADY_CHOSEN,
			"Diese Meisterschaft ist schon gewählt."
		)
	var updated: Dictionary[String, String] = choices.duplicate()
	updated[String(theme_id)] = String(option_id)
	return PassiveSpecializationPlan.create(updated)
