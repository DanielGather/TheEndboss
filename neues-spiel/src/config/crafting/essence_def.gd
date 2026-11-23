class_name EssenceDef
extends Resource
## Eine Stufe der Essenzen (PRD Essenzen 2): wozu zwei von ihr zusammengeführt werden und was sie in
## der Schmiede bringt. Die Qualitäts-Boni kommen zu den Chancen ohne Zusatz dazu, Veredelung und
## Extra-Sockel werden danach unabhängig gewürfelt.

@export_group("Essenz")
## Item-ID der Essenz, ein Material (z. B. "essence_small").
@export var item_id: String = ""
## Item-ID der nächsten Stufe: Zwei dieser Essenzen werden zu einer davon. Leer = höchste Stufe, sie
## lässt sich nicht weiter zusammenführen.
@export var next_item_id: String = ""

@export_group("Qualität")
## Zusätzliche Chance auf Gut, zu der Chance ohne Zusatz (0 bis 1).
@export_range(0.0, 1.0, 0.001) var good_bonus: float = 0.0
## Zusätzliche Chance auf Erlesen, zu der Chance ohne Zusatz (0 bis 1).
@export_range(0.0, 1.0, 0.001) var fine_bonus: float = 0.0
## Zusätzliche Chance auf Meisterwerk, zu der Chance ohne Zusatz (0 bis 1).
@export_range(0.0, 1.0, 0.001) var masterwork_bonus: float = 0.0
## Zusätzliche Chance auf Kunstwerk, zu der Chance ohne Zusatz (0 bis 1).
@export_range(0.0, 1.0, 0.001) var artwork_bonus: float = 0.0

@export_group("Veredelung")
## Chance, dass das Stück veredelt wird (0 bis 1; 1 = immer). 0 = keine Veredelung.
@export_range(0.0, 1.0, 0.001) var refine_chance: float = 0.0
## Wie viele verschiedene, zufällige Werte des Stücks verstärkt werden.
@export_range(0, 10) var refine_stat_count: int = 0
## Bonus je verstärktem Wert (0,1 = +10 %), zusätzlich zu Qualität und Upgrade.
@export_range(0.0, 1.0, 0.01) var refine_bonus: float = 0.0

@export_group("Extra-Sockel")
## Chance auf genau einen Extra-Sockel (0 bis 1).
@export_range(0.0, 1.0, 0.001) var extra_socket_one_chance: float = 0.0
## Chance auf zwei Extra-Sockel (0 bis 1). Mit der Chance auf einen zusammen höchstens 1.
@export_range(0.0, 1.0, 0.001) var extra_socket_two_chance: float = 0.0


## Die Qualitäts-Boni je Stufe außer Normal.
func get_quality_bonuses() -> Dictionary[ItemQuality.Tier, float]:
	return {
		ItemQuality.Tier.GOOD: good_bonus,
		ItemQuality.Tier.FINE: fine_bonus,
		ItemQuality.Tier.MASTERWORK: masterwork_bonus,
		ItemQuality.Tier.ARTWORK: artwork_bonus,
	}


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Items existieren, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id darf nicht leer sein.")
	if next_item_id == item_id:
		problems.append("next_item_id darf nicht die Essenz selbst sein.")
	var quality_total := 0.0
	var bonuses := get_quality_bonuses()
	for tier in bonuses:
		problems.append_array(
			ConfigChecks.find_range_problems(
				"Bonus %s" % ItemQuality.get_key_name(tier), bonuses[tier], 0.0, 1.0
			)
		)
		quality_total += bonuses[tier]
	if quality_total > 1.0 + 0.000001:
		problems.append(
			"Die Qualitäts-Boni zusammen dürfen 1 nicht übersteigen (sind %s)." % quality_total
		)
	problems.append_array(_find_refine_problems())
	problems.append_array(
		ConfigChecks.find_range_problems(
			"extra_socket_one_chance", extra_socket_one_chance, 0.0, 1.0
		)
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"extra_socket_two_chance", extra_socket_two_chance, 0.0, 1.0
		)
	)
	if extra_socket_one_chance + extra_socket_two_chance > 1.0 + 0.000001:
		problems.append("Die Chancen auf Extra-Sockel zusammen dürfen 1 nicht übersteigen.")
	return problems


## Veredelung: ganz oder gar nicht. Mit einer Chance braucht sie Werte und einen Bonus.
func _find_refine_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_range_problems("refine_chance", refine_chance, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_range_problems("refine_bonus", refine_bonus, 0.0, 1.0))
	if refine_stat_count < 0:
		problems.append("refine_stat_count darf nicht negativ sein (ist %d)." % refine_stat_count)
	if refine_chance > 0.0 and (refine_stat_count <= 0 or refine_bonus <= 0.0):
		problems.append(
			"Mit refine_chance > 0 brauchen refine_stat_count und refine_bonus Werte über 0."
		)
	return problems
