class_name CompanionLeaderRule
extends PassiveRuleDef
## Schlüsselknoten Herdenführer (PRD Zauber, Auslöser, Runenwörter 4.9): Begleiter machen doppelten
## Schaden, alle anderen Zauber und Fähigkeiten machen weniger. Wie die anderen Schadens-Regeln
## gilt er für Treffer, nicht für Takte (Brand, Pfützen, Felder). Der Faktor kommt nach den anderen
## Schadens-Regeln dazu (mal, nicht plus). Begleiter sind im Dungeon die Treffer der Glutgeister
## (Stöße, Erbe, Opferglut, Wiederkehr), im Boss-Kampf alle Treffer des Zaubers, wenn er ein
## Begleiter-Zauber ist (Kunstwerke zählen nie dazu).

@export_group("Wirkung")
## So viel Prozent mehr Schaden machen die Treffer der Begleiter (100 = doppelt; ab 0). Beispiel:
## 100.
@export var companion_damage_percent: float = 100.0
## So viel Prozent weniger Schaden machen alle anderen Treffer (0 bis unter 100). Beispiel: 70.
@export var other_damage_reduction_percent: float = 70.0


## Faktor auf einen Treffer: 2 für Begleiter, 0,3 für alles andere (bei den Werten oben).
func get_damage_factor(is_companion_hit: bool) -> float:
	if is_companion_hit:
		return 1.0 + companion_damage_percent / 100.0
	return 1.0 - other_damage_reduction_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_non_negative_problems(
		"companion_damage_percent", companion_damage_percent
	)
	if other_damage_reduction_percent < 0.0 or other_damage_reduction_percent >= 100.0:
		problems.append(
			(
				"other_damage_reduction_percent muss zwischen 0 und unter 100 liegen (ist %s)."
				% other_damage_reduction_percent
			)
		)
	return problems
