class_name GuideRuneBonusDef
extends CorruptionBonusDef
## Leitrune (PRD Barriere/Schwarzglut/Verderben 6.4, zweischneidig): Sie wirkt selbst nicht (weder
## Wirkung noch Preis noch Element); die Rune im Platz rechts daneben wirkt höher. Im letzten Platz
## tut sie nichts.

@export_group("Leitrune")
## Um so viele Stufen wirkt die Rune rechts daneben höher (mindestens 1). Beispiel: 1.
@export var neighbor_level_bonus: int = 1

## Wirkt sie gebändigt auch selbst (`tamed`)? Nur im Aufbau des Stabs, nie in der Config.
var _also_acts: bool = false


func acts_itself() -> bool:
	return _also_acts


## Gebändigt: Sie wirkt auch selbst (und hebt weiter die Rune rechts daneben).
func tamed() -> CorruptionBonusDef:
	var copy := duplicate() as GuideRuneBonusDef
	copy._also_acts = true
	return copy


func get_neighbor_level_bonus() -> int:
	return neighbor_level_bonus


func get_placeholder_values() -> Dictionary[String, String]:
	return {"levels": str(neighbor_level_bonus)}


func validate() -> Array[String]:
	var problems := super()
	if neighbor_level_bonus < 1:
		problems.append(
			"neighbor_level_bonus muss mindestens 1 sein (ist %d)." % neighbor_level_bonus
		)
	return problems
