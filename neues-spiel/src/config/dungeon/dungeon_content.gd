class_name DungeonContent
extends Resource
## Alles, was zum Dungeon gehört, in einem Objekt: die Config des Laufs, die Fähigkeiten mit ihren
## Optionen, die Gegner und die Dev-Schalter. Es ist ein Teil des `GameContent` (Feld `dungeon`);
## `validate()` prüft die Teile und was einer allein nicht wissen kann: Die Gegner der Wellen
## existieren, Gegner-IDs sind eindeutig. Die Items der Drops prüft `GameContent`, denn nur dort
## gibt es die Items. Die Domain-Funktionen des Dungeons bekommen die einzelnen Teile als
## Parameter, nie dieses Objekt als Ganzes, wo ein Teil genügt (Beispiel:
## `AbilityStats.compute(ability_def, ...)`).

@export_group("Lauf")
## Welt, Wellen, Endbedingung, Leveling, Zielwahl, Beute.
@export var dungeon_config: DungeonConfig

@export_group("Fähigkeiten")
## Feuerball, die drei freischaltbaren Fähigkeiten und alle Level-up-Optionen.
@export var abilities: DungeonAbilitiesConfig

@export_group("Gegner")
## Alle Gegner (Nahkämpfer, Schützen, Magier). Eine Welle nennt sie über die `id`.
@export var enemies: Array[EnemyDef] = []

@export_group("Testen")
## Schalter zum lokalen Testen; wirken nur im Debug-Build.
@export var dev_config: DungeonDevConfig


## Der Gegner mit dieser ID, oder `null`, wenn es keinen gibt.
func get_enemy(enemy_id: String) -> EnemyDef:
	for enemy_def in enemies:
		if enemy_def != null and enemy_def.id == enemy_id:
			return enemy_def
	return null


## Prüft sich selbst und die Verweise untereinander (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if dungeon_config == null:
		problems.append("dungeon_config fehlt.")
	else:
		_append_prefixed(problems, "dungeon_config", dungeon_config.validate())
	if abilities == null:
		problems.append("abilities fehlt.")
	else:
		_append_prefixed(problems, "abilities", abilities.validate())
	if dev_config == null:
		problems.append("dev_config fehlt.")
	else:
		_append_prefixed(problems, "dev_config", dev_config.validate())

	problems.append_array(_find_enemy_problems())
	problems.append_array(_find_wave_reference_problems())
	return problems


func _find_enemy_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[String, bool] = {}
	for enemy_index in enemies.size():
		var enemy_def := enemies[enemy_index]
		if enemy_def == null:
			problems.append("enemies[%d] fehlt." % enemy_index)
			continue
		_append_prefixed(problems, 'Gegner "%s"' % enemy_def.id, enemy_def.validate())
		if seen_ids.has(enemy_def.id):
			problems.append('doppelte Gegner-ID "%s".' % enemy_def.id)
		seen_ids[enemy_def.id] = true
	return problems


## Jeder Eintrag jeder Welle nennt einen Gegner, den es gibt.
func _find_wave_reference_problems() -> Array[String]:
	var problems: Array[String] = []
	if dungeon_config == null:
		return problems

	for wave_index in dungeon_config.waves.size():
		var wave := dungeon_config.waves[wave_index]
		if wave == null:
			continue
		for entry_index in wave.spawns.size():
			var entry := wave.spawns[entry_index]
			if entry == null or entry.enemy_id.is_empty() or get_enemy(entry.enemy_id) != null:
				continue
			problems.append(
				(
					'waves[%d].spawns[%d]: Gegner "%s" ist unbekannt.'
					% [wave_index, entry_index, entry.enemy_id]
				)
			)
	return problems


func _append_prefixed(
	problems: Array[String], prefix: String, child_problems: Array[String]
) -> void:
	for child_problem in child_problems:
		problems.append("%s: %s" % [prefix, child_problem])
