class_name TargetKindDamageRule
extends PassiveRuleDef
## Mehr Schaden gegen eine Art von Ziel (PRD Berufungen und Passivbaum 5.1: Großwild gegen Elite
## und Bosse, Schwarmbrecher gegen normale Gegner): auf jeden Treffer, nicht auf Takte (Brand,
## Pfützen, Felder), im Dungeon und im Boss-Kampf. Im Dungeon ist ein Gegner mit Elite-Affixen ein
## Elite, jeder andere normal; im Boss-Kampf ist der Boss ein Boss, seine Diener (Adds, Anker,
## Käfig) sind normal. Mehrere Regeln zählen zusammen, zusammen mit den anderen Schadens-Regeln
## (`CharacterRules`).

## Die Art eines Ziels.
enum TargetKind { NORMAL, ELITE, BOSS }

@export_group("Schaden")
## So viel Prozent mehr Schaden gegen normale Gegner. Beispiel: 1 (kleiner Knoten Schwarmbrecher).
@export var normal_damage_percent: float = 0.0
## So viel Prozent mehr Schaden gegen Elite-Gegner. Beispiel: 1 (kleiner Knoten Großwild).
@export var elite_damage_percent: float = 0.0
## So viel Prozent mehr Schaden gegen Bosse. Beispiel: 1 (kleiner Knoten Großwild).
@export var boss_damage_percent: float = 0.0


## Der Zuschlag in Prozent gegen ein Ziel dieser Art.
func get_percent(kind: TargetKind) -> float:
	match kind:
		TargetKind.ELITE:
			return elite_damage_percent
		TargetKind.BOSS:
			return boss_damage_percent
	return normal_damage_percent


func validate() -> Array[String]:
	var values: Dictionary[String, float] = {
		"normal_damage_percent": normal_damage_percent,
		"elite_damage_percent": elite_damage_percent,
		"boss_damage_percent": boss_damage_percent,
	}
	var problems: Array[String] = []
	var total := 0.0
	for field_name in values:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(field_name, values[field_name])
		)
		total += absf(values[field_name])
	if total == 0.0:
		problems.append("gibt nichts (alle Werte 0).")
	return problems
