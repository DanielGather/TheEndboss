class_name TierOverrideDef
extends Resource
## Überschreibungen einer einzelnen Stufe eines Dungeons (`tierOverrides[tier]` in
## PRD_Dungeon_Skalierung 10): die oberste Ebene der Override-Hierarchie. Beispiel: Auf Stufe 10 der
## Krypta ist die Elite-Grundwahrscheinlichkeit fest 5 %.

@export_group("Stufe")
## Für welche Stufe die Überschreibungen gelten (mindestens 1). Je Stufe höchstens ein Eintrag.
@export var tier: int = 1

@export_group("Überschreibungen")
## Andere Gegner-Skalierung auf dieser Stufe (optional).
@export var scaling: EnemyScalingOverride
## Anderer Director auf dieser Stufe (optional).
@export var director: DirectorOverride
## Andere Elite-Werte auf dieser Stufe (optional).
@export var elite: EliteOverride
## Andere empfohlene Stärke auf dieser Stufe (optional).
@export var power: RecommendedPowerOverride
## Andere Gewichtung der Ausrüstung auf dieser Stufe (optional).
@export var stat_weights: StatWeightsOverride
## IDs von Modifikatoren, die auf dieser Stufe zusätzlich gelten.
@export var add_modifiers: PackedStringArray = PackedStringArray()
## Ersetzt den Gegner-Pool des Dungeons auf dieser Stufe komplett (leer = der Pool des Dungeons).
@export var enemy_pool: Array[EnemyPoolEntry] = []
## Überschreibungen einzelner Gegner auf dieser Stufe; sie gelten nach denen des Dungeons.
@export var enemy_overrides: Array[DungeonEnemyOverride] = []


## Die Überschreibung für diesen Gegner auf dieser Stufe, oder `null`.
func find_enemy_override(enemy_id: String) -> DungeonEnemyOverride:
	for enemy_override in enemy_overrides:
		if enemy_override != null and enemy_override.enemy_id == enemy_id:
			return enemy_override
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if tier < 1:
		problems.append("tier muss mindestens 1 sein (ist %d)." % tier)
	_append_override_problems(problems, "scaling", scaling)
	_append_override_problems(problems, "director", director)
	_append_override_problems(problems, "elite", elite)
	_append_override_problems(problems, "power", power)
	_append_override_problems(problems, "stat_weights", stat_weights)
	for override_index in enemy_overrides.size():
		var enemy_override := enemy_overrides[override_index]
		if enemy_override == null:
			problems.append("enemy_overrides[%d] fehlt." % override_index)
			continue
		for override_problem in enemy_override.validate():
			problems.append("enemy_overrides[%d]: %s" % [override_index, override_problem])
	return problems


func _append_override_problems(
	problems: Array[String], property_name: String, field_override: ConfigOverride
) -> void:
	if field_override == null:
		return
	for override_problem in field_override.find_problems():
		problems.append("%s: %s" % [property_name, override_problem])
