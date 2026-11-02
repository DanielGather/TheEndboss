class_name DungeonDef
extends Resource
## Ein Dungeon als reiner Config-Eintrag (`DungeonDef` in PRD_Dungeon_Skalierung 10): Name, Stufen,
## feste Wellen, Endbedingung und die Überschreibungen der Skalierung. Ein neuer Dungeon ist eine
## neue `.tres` dieser Klasse in `DungeonContent.dungeons`, ohne Code. Die Welt, das
## Leveling und die Beute stehen in der `DungeonConfig` und gelten für alle Dungeons.
##
## Was Etappe 1 des PRD enthält: Stufen, feste Wellen (der bisherige Ablauf, "scripted"),
## Endbedingung und die Override-Hierarchie. Gegner-Pool, Director-Betrieb, Modifikatoren,
## Overtime und Boss kommen mit ihren PRD-Schritten.

@export_group("Dungeon")
## Eindeutige ID (z. B. "crypt").
@export var id: String = ""
## Name im Spiel.
@export var display_name: String = ""
## Kurze Beschreibung für die Auswahl.
@export var description: String = ""
## Reihenfolge in der Auswahl, kleinste zuerst. Der Dungeon mit der kleinsten Zahl ist der erste.
@export var sort_order: int = 0

@export_group("Stufen")
## Niedrigste Stufe (mindestens 1), meist 1. Auf ihr beginnt der Lauf.
@export var min_tier: int = 1
## Höchste Stufe (mindestens `min_tier`). 0 = unbegrenzt.
@export var max_tier: int = 0

@export_group("Ablauf")
## Wann der Lauf endet (z. B. alle besiegen nach der letzten Welle).
@export var end_condition: DungeonEndCondition
## Die festen Wellen (der bisherige Ablauf). Pro Welle stellst du ein, WELCHE Gegner und WIE VIELE
## davon kommen. Läuft eine Welle ab, bevor alle Einheiten gespawnt sind, spawnt der Rest nicht mehr
## nach; die nächste Welle beginnt trotzdem pünktlich.
@export var scripted_waves: Array[DungeonWaveDef] = []

@export_group("Überschreibungen")
## Andere Gegner-Skalierung in diesem Dungeon (Ebene 3 der Hierarchie, optional).
@export var scaling: EnemyScalingOverride
## Anderer Director in diesem Dungeon (Ebene 3, optional).
@export var director: DirectorOverride
## Andere Elite-Werte in diesem Dungeon (Ebene 3, optional).
@export var elite: EliteOverride
## Überschreibungen einzelner Gegner in diesem Dungeon (Ebene 4): andere Basiswerte oder Skalierung.
## Je Gegner höchstens ein Eintrag.
@export var enemy_overrides: Array[DungeonEnemyOverride] = []
## Überschreibungen einzelner Stufen (Ebene 5, die oberste). Je Stufe höchstens ein Eintrag.
@export var tier_overrides: Array[TierOverrideDef] = []


## Gibt es diese Stufe in diesem Dungeon?
func has_tier(tier: int) -> bool:
	return tier >= min_tier and (max_tier == 0 or tier <= max_tier)


## Die Überschreibung dieses Gegners in diesem Dungeon, oder `null`.
func find_enemy_override(enemy_id: String) -> DungeonEnemyOverride:
	for enemy_override in enemy_overrides:
		if enemy_override != null and enemy_override.enemy_id == enemy_id:
			return enemy_override
	return null


## Die Überschreibungen dieser Stufe, oder `null`.
func find_tier_override(tier: int) -> TierOverrideDef:
	for tier_override in tier_overrides:
		if tier_override != null and tier_override.tier == tier:
			return tier_override
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Gegner existieren und die Basisfelder
## zu ihnen passen, prüft `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	problems.append_array(_find_tier_problems())
	problems.append_array(_find_wave_problems())
	problems.append_array(_find_override_problems())
	return problems


func _find_tier_problems() -> Array[String]:
	var problems: Array[String] = []
	if min_tier < 1:
		problems.append("min_tier muss mindestens 1 sein (ist %d)." % min_tier)
	if max_tier != 0 and max_tier < min_tier:
		problems.append(
			(
				"max_tier (%d) darf nicht unter min_tier (%d) liegen (0 = unbegrenzt)."
				% [max_tier, min_tier]
			)
		)
	return problems


func _find_wave_problems() -> Array[String]:
	var problems: Array[String] = []
	if scripted_waves.is_empty():
		problems.append("scripted_waves ist leer.")
	for wave_index in scripted_waves.size():
		var wave := scripted_waves[wave_index]
		if wave == null:
			problems.append("scripted_waves[%d] fehlt." % wave_index)
			continue
		for wave_problem in wave.validate():
			problems.append("scripted_waves[%d]: %s" % [wave_index, wave_problem])

	if end_condition == null:
		problems.append("end_condition fehlt.")
		return problems
	for end_problem in end_condition.validate():
		problems.append("end_condition: %s" % end_problem)
	var valid_waves: Array[DungeonWaveDef] = []
	for wave in scripted_waves:
		if wave != null:
			valid_waves.append(wave)
	for end_problem in end_condition.find_wave_problems(valid_waves):
		problems.append("end_condition: %s" % end_problem)
	return problems


func _find_override_problems() -> Array[String]:
	var problems: Array[String] = []
	for override_name: String in ["scaling", "director", "elite"]:
		var field_override: ConfigOverride = get(override_name)
		if field_override == null:
			continue
		for override_problem in field_override.find_problems():
			problems.append("%s: %s" % [override_name, override_problem])

	var seen_enemy_ids: Dictionary[String, bool] = {}
	for override_index in enemy_overrides.size():
		var enemy_override := enemy_overrides[override_index]
		if enemy_override == null:
			problems.append("enemy_overrides[%d] fehlt." % override_index)
			continue
		for override_problem in enemy_override.validate():
			problems.append("enemy_overrides[%d]: %s" % [override_index, override_problem])
		if seen_enemy_ids.has(enemy_override.enemy_id):
			problems.append('enemy_overrides: doppelter Gegner "%s".' % enemy_override.enemy_id)
		seen_enemy_ids[enemy_override.enemy_id] = true

	var seen_tiers: Dictionary[int, bool] = {}
	for override_index in tier_overrides.size():
		var tier_override := tier_overrides[override_index]
		if tier_override == null:
			problems.append("tier_overrides[%d] fehlt." % override_index)
			continue
		for override_problem in tier_override.validate():
			problems.append("tier_overrides[%d]: %s" % [override_index, override_problem])
		if seen_tiers.has(tier_override.tier):
			problems.append("tier_overrides: doppelte Stufe %d." % tier_override.tier)
		seen_tiers[tier_override.tier] = true
	return problems
