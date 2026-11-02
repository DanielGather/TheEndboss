class_name SplitEffect
extends AffixEffect
## Der Affix "Teilend" (`split` in PRD_Dungeon_Skalierung 8.2): Stirbt der Elite, zerfällt er in
## mehrere kleinere Kopien. Die Kopien haben nur das Aussehen des Elites (Ring in dessen Farbe),
## aber keine Elite-Werte und keine Affixe, also auch keine weitere Teilung.

@export_group("Elite")
## Zusätzlicher Größenfaktor des Elites mit diesem Affix, auf dessen Elite-Größe (größer als 0).
## Beispiel: 1.2 = 20 % größer als ein anderer Elite, damit die Teilung schon vorher auffällt.
@export var elite_size_multiplier: float = 1.2

@export_group("Kopien")
## Wie viele Kopien entstehen (mindestens 1). Beispiel: 2.
@export var count: int = 2
## Leben jeder Kopie als Anteil des Lebens des toten Elites (größer als 0). Beispiel: 0.4.
@export var child_hp_multiplier: float = 0.4
## Größe jeder Kopie im Verhältnis zu einem normalen Gegner (größer als 0). Beispiel: 0.7.
@export var child_size_scale: float = 0.7
## Abstand der Kopien zur Todesstelle in Einheiten (mindestens 0); sie verteilen sich gleichmäßig
## im Kreis. Beispiel: 30.
@export var spread_px: float = 30.0


func get_elite_size_multiplier() -> float:
	return elite_size_multiplier


func create_splits(
	position: Vector2, dead_def: EnemyDef, has_entered_world: bool
) -> Array[SplitSpawn]:
	var splits: Array[SplitSpawn] = []
	for child_index in count:
		var direction := Vector2.from_angle(TAU * child_index / count)
		splits.append(
			SplitSpawn.create(
				dead_def.id,
				position + direction * spread_px,
				dead_def.hp * child_hp_multiplier,
				child_size_scale,
				has_entered_world
			)
		)
	return splits


func get_description_values() -> Dictionary[String, String]:
	return {
		"anzahl": str(count),
		"prozent": UpgradeStrengthTexts.format_number(child_hp_multiplier * 100.0),
	}


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	problems.append_array(
		ConfigChecks.find_positive_problems("child_hp_multiplier", child_hp_multiplier)
	)
	problems.append_array(ConfigChecks.find_positive_problems("child_size_scale", child_size_scale))
	problems.append_array(
		ConfigChecks.find_positive_problems("elite_size_multiplier", elite_size_multiplier)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("spread_px", spread_px))
	return problems
