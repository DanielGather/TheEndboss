class_name LifeCapRule
extends PassiveRuleDef
## Schlüsselknoten Am Abgrund (PRD Berufungen und Passivbaum 5.2): Das Leben füllt sich nie über
## einen Anteil des maximalen Lebens (die Figur beginnt dort); dafür macht sie mehr Schaden.
## Heilung darüber füllt mit Überfluss die Barriere. Was auf fehlendes Leben schaut (Schmerzrausch,
## Wundfieber), sieht das gedeckelte Leben. Die Lebensleiste zeigt die Grenze als Marke. Der
## Schaden gilt wie die anderen Schadens-Regeln für Treffer, nicht für Takte.

@export_group("Grenze")
## Höchstens so viel Prozent des maximalen Lebens. Beispiel: 35.
@export var life_cap_percent: float = 35.0

@export_group("Wirkung")
## So viel Prozent mehr Schaden, immer. Beispiel: 40.
@export var damage_percent: float = 40.0


## Die Grenze als Anteil (0,35 bei 35 %).
func get_cap_ratio() -> float:
	return life_cap_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_range_problems(
		"life_cap_percent", life_cap_percent, 1.0, 100.0
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("damage_percent", damage_percent))
	return problems
