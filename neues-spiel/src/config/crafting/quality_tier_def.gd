class_name QualityTierDef
extends Resource
## Eine Qualitätsstufe (PRD Crafting-Qualität 3): Anzeige, Farbe, Bonus auf alle Werte und die
## Chance, sie beim Herstellen zu bekommen. Die Chance wächst mit dem Abstand zwischen
## Berufslevel und Rezept-Level von `chance_start` bis `chance_max` (siehe `QualityConfig`).

@export_group("Stufe")
## Welche Stufe diese Definition beschreibt. Jede Stufe kommt in der `QualityConfig` einmal vor.
@export var tier: ItemQuality.Tier = ItemQuality.Tier.NORMAL

@export_group("Anzeige")
## Name der Stufe in der Oberfläche, zum Beispiel "Meisterwerk".
@export var display_name: String = ""
## Farbe der Stufe in Namen, Rand und Texten.
@export var color: Color = Color.WHITE

@export_group("Wirkung")
## Bonus auf alle Werte des Items. 0.20 = +20 %.
@export var stat_bonus: float = 0.0

@export_group("Chance")
## Chance, wenn das Berufslevel dem Rezept-Level entspricht. 0.03 = 3 %. Normal hat keine Chance,
## es ist der Rest.
@export var chance_start: float = 0.0
## Chance, wenn das Berufslevel `levels_to_max` Level über dem Rezept-Level liegt. Nie unter
## `chance_start`.
@export var chance_max: float = 0.0
## Chance, dass ein gefundenes Stück diese Stufe hat (PRD Item-Affixe 4.7). 0.04 = 4 %. Normal ist
## auch hier der Rest.
@export var find_chance: float = 0.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Dass jede Stufe nur einmal vorkommt und die
## Chancen zusammen höchstens 100 % ergeben, prüft die `QualityConfig`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if color.a <= 0.0:
		problems.append("color darf nicht durchsichtig sein.")
	problems.append_array(ConfigChecks.find_non_negative_problems("stat_bonus", stat_bonus))
	problems.append_array(ConfigChecks.find_range_problems("chance_start", chance_start, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_range_problems("chance_max", chance_max, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_range_problems("find_chance", find_chance, 0.0, 1.0))
	if chance_max < chance_start:
		problems.append(
			(
				"chance_max (%s) darf nicht unter chance_start (%s) liegen."
				% [chance_max, chance_start]
			)
		)
	if tier == ItemQuality.Tier.NORMAL:
		problems.append_array(_find_normal_tier_problems())
	return problems


## Normal ist der Rest nach allen Würfen und gibt keinen Bonus.
func _find_normal_tier_problems() -> Array[String]:
	var problems: Array[String] = []
	if chance_start != 0.0:
		problems.append("chance_start muss bei Normal 0 sein, Normal ist der Rest.")
	if chance_max != 0.0:
		problems.append("chance_max muss bei Normal 0 sein, Normal ist der Rest.")
	if find_chance != 0.0:
		problems.append("find_chance muss bei Normal 0 sein, Normal ist der Rest.")
	if stat_bonus != 0.0:
		problems.append("stat_bonus muss bei Normal 0 sein.")
	return problems
