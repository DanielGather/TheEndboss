class_name BlackEmberConfig
extends Resource
## Schwarzglut (PRD Barriere/Schwarzglut/Verderben 5): das Item, woher sie fällt (Boss-Sieg, Elite,
## Schatz-Goblin) und was das Zerlegen einer Rune gibt. Eine Instanz in `RuneCatalog.black_ember`.
## Verwendung: Verderben (Etappe 6), später der Wechsel der Berufung (PRD 4).

@export_group("Item")
## Item-ID der Schwarzglut (ein stapelbares Material in `GameContent.items`).
@export var item_id: String = "black_ember"
## Akzentfarbe der Schwarzglut (Regel 14): Dunkelkarmesin, für Hervorhebungen und Schein. Zu dunkel
## für Text auf dunklem Grund.
@export var accent_color: Color = Color(0.55, 0.06, 0.13)

@export_group("Boss-Sieg")
## Ab dieser Boss-Stufe gibt jeder Sieg Schwarzglut (ab 1). Beispiel: 3.
@export var boss_min_tier: int = 3
## So viel Schwarzglut gibt ein Sieg ab `boss_min_tier` (mindestens 0). Beispiel: 1.
@export var boss_quantity: int = 1
## Ab dieser Boss-Stufe gibt ein Sieg `boss_higher_quantity` (nicht unter `boss_min_tier`).
## Beispiel: 5.
@export var boss_higher_from_tier: int = 5
## So viel Schwarzglut gibt ein Sieg ab `boss_higher_from_tier` (mindestens 0). Beispiel: 2.
@export var boss_higher_quantity: int = 2
## So viel gibt jeder Sieg über einen Boss mit fester Menge (der Archivar; mindestens 0).
## Beispiel: 1.
@export var untiered_boss_quantity: int = 1

@export_group("Dungeon")
## Chance je erlegtem Elite auf eine Schwarzglut (0 bis 1). Beispiel: 0,01.
@export_range(0.0, 1.0, 0.001) var elite_chance: float = 0.01
## Chance des erlegten Schatz-Goblins auf eine Schwarzglut (0 bis 1). Beispiel: 0,1.
@export_range(0.0, 1.0, 0.001) var goblin_chance: float = 0.1

@export_group("Zerlegen")
## Ab dieser Stufe lässt sich eine Unterstützungs-Rune zerlegen (1 bis höchste Stufe). Beispiel: 3.
@export var dismantle_min_level: int = 3
## So viel Schwarzglut gibt eine zerlegte Rune (mindestens 1). Beispiel: 1.
@export var dismantle_quantity: int = 1


## Prüft sich selbst gegen den Katalog (Regel 8). Leere Liste = gültig. Ob es das Item gibt, prüft
## `RuneContentCheck`.
func validate(catalog: RuneCatalog) -> Array[String]:
	var problems: Array[String] = []
	if item_id.is_empty():
		problems.append("item_id fehlt.")
	for chance_name: String in ["elite_chance", "goblin_chance"]:
		problems.append_array(
			ConfigChecks.find_range_problems(chance_name, get(chance_name), 0.0, 1.0)
		)
	if boss_min_tier < 1:
		problems.append("boss_min_tier muss mindestens 1 sein (ist %d)." % boss_min_tier)
	if boss_higher_from_tier < maxi(boss_min_tier, 1):
		problems.append(
			(
				"boss_higher_from_tier darf nicht unter boss_min_tier liegen (ist %d)."
				% boss_higher_from_tier
			)
		)
	for quantity_name: String in [
		"boss_quantity", "boss_higher_quantity", "untiered_boss_quantity"
	]:
		var quantity: int = get(quantity_name)
		if quantity < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [quantity_name, quantity])
	var max_level := catalog.config.max_level if catalog != null and catalog.config != null else 1
	if dismantle_min_level < 1 or dismantle_min_level > max_level:
		problems.append(
			(
				"dismantle_min_level muss von 1 bis %d liegen (ist %d)."
				% [max_level, dismantle_min_level]
			)
		)
	if dismantle_quantity < 1:
		problems.append("dismantle_quantity muss mindestens 1 sein (ist %d)." % dismantle_quantity)
	return problems
