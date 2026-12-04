class_name SpellEchoRule
extends PassiveRuleDef
## Schlüsselknoten Zauberecho (PRD Berufungen und Passivbaum 5.2): Jeder Wurf des Start-Zaubers
## kommt nach kurzer Zeit ein zweites Mal (dieselben Werte, ohne neue Kosten); dafür ist seine
## Abklingzeit länger. Gilt für jeden Start-Zauber, im Dungeon und im Boss-Kampf.

@export_group("Echo")
## Nach so vielen Millisekunden kommt der Wurf ein zweites Mal. Beispiel: 200.
@export var echo_delay_ms: float = 200.0

@export_group("Preis")
## So viel Prozent länger ist die Abklingzeit des Start-Zaubers (nach allen Verringerungen).
## Beispiel: 80.
@export var cooldown_increase_percent: float = 80.0


## Faktor auf die Abklingzeit (1,8 bei 80 %).
func get_cooldown_factor() -> float:
	return 1.0 + cooldown_increase_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("echo_delay_ms", echo_delay_ms)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"cooldown_increase_percent", cooldown_increase_percent
		)
	)
	return problems
