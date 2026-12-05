class_name BloodlettingBonusDef
extends CorruptionBonusDef
## Aderlass (PRD Barriere/Schwarzglut/Verderben 6.4, zweischneidig): Die Rune wirkt höher;
## jeder Wurf des Zaubers kostet einen Anteil des maximalen Lebens (nie tödlich, die Barriere
## zahlt nicht, `CorruptionCast.pay_cost`; mit dem Schlüsselknoten Geisterhaut zahlt sie doch).

@export_group("Aderlass")
## Um so viele Stufen wirkt die Rune höher (mindestens 1). Beispiel: 1.
@export var level_bonus: int = 1
## Kosten je Wurf in Prozent des maximalen Lebens (über 0). Beispiel: 1.
@export var life_cost_percent: float = 1.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.cast_life_cost_share += life_cost_percent / 100.0


func get_own_level_bonus(_is_only_rune: bool) -> int:
	return level_bonus


## Gebändigt: Der Wurf kostet kein Leben.
func tamed() -> CorruptionBonusDef:
	var copy := duplicate() as BloodlettingBonusDef
	copy.life_cost_percent = 0.0
	return copy


func get_placeholder_values() -> Dictionary[String, String]:
	return {"levels": str(level_bonus), "percent": _format(life_cost_percent)}


func validate() -> Array[String]:
	var problems := super()
	if level_bonus < 1:
		problems.append("level_bonus muss mindestens 1 sein (ist %d)." % level_bonus)
	problems.append_array(_find_positive_percent_problems("life_cost_percent", life_cost_percent))
	return problems
