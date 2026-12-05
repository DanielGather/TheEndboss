class_name WinterGraveWordEffect
extends RuneWordEffect
## Runenwort Wintergrab (Frostwechsel → Glutbersten, PRD 6.3): Die Explosion der Geschosse füllt bei
## allen Getroffenen Kälte (Punkte auf der Skala bis 100, `EnemyChill.MAX_CHILL`) zusätzlich zur
## Kälte aus ihrem Schaden. Im Boss-Kampf füllt sie die Frostleiste (Bosse frieren nicht ein, PRD
## Elemente und Zustände 6.6) um einen kleineren Wert.

## Kälte, die die Explosion im Dungeon bei jedem Getroffenen füllt (über 0, höchstens 100).
## Beispiel: 30.
@export var chill_points: float = 30.0
## Füllung der Frostleiste je Explosion am Boss oder Diener im Boss-Kampf (über 0, höchstens 100).
## Beispiel: 6.
@export var boss_frost_points: float = 6.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_winter_grave(chill_points, boss_frost_points)


func _get_values() -> Dictionary[String, float]:
	return {"chill": chill_points, "boss": boss_frost_points}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	for field_name: String in ["chill_points", "boss_frost_points"]:
		problems.append_array(
			ConfigChecks.find_range_problems(field_name, float(get(field_name)), 0.001, 100.0)
		)
	return problems
