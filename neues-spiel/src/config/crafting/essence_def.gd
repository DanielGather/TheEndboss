class_name EssenceDef
extends Resource
## Eine Stufe der Essenzen (PRD Essenzen 2): wozu zwei von ihr zusammengeführt werden und in welchem
## Tier-Fenster sie beim Umschmieden würfelt (PRD Item-Umschmieden 4.2). Was sie früher beim
## Schmieden brachte (Qualität, Veredelung, Extra-Sockel), ist mit dem Item-Umbau entfallen.

@export_group("Essenz")
## Item-ID der Essenz, ein Material (z. B. "essence_small").
@export var item_id: String = ""
## Item-ID der nächsten Stufe: Zwei dieser Essenzen werden zu einer davon. Leer = höchste Stufe, sie
## lässt sich nicht weiter zusammenführen.
@export var next_item_id: String = ""

@export_group("Umschmieden")
## Das beste Tier, das ein Affix beim Neu würfeln mit dieser Essenz bekommen kann (1 bis 6, die
## kleinere Zahl). Die Herkunfts-Grenze des Stücks kann es noch verschlechtern.
@export var reforge_best_tier: int = GearAffixDef.TIER_COUNT
## Das schlechteste Tier, das ein Affix beim Neu würfeln mit dieser Essenz bekommen kann (1 bis 6,
## die größere Zahl).
@export var reforge_worst_tier: int = GearAffixDef.TIER_COUNT
## Welche Stückzahl-Affixe beim Neu würfeln mit dieser Essenz erscheinen können, wenn die Herkunft
## des Stücks sie auch fallen lässt (PRD 4.2: +1 Geschoss nur mit Überragender und Glorreicher).
@export var count_affix_ids: Array[StringName] = []


## Das Tier-Fenster des Neu würfelns (ohne Herkunfts-Grenze), als Fenster ab Stufe 1.
func get_tier_window() -> GearTierWindowDef:
	var window := GearTierWindowDef.new()
	window.best_tier = reforge_best_tier
	window.worst_tier = reforge_worst_tier
	return window


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Items existieren, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id darf nicht leer sein.")
	if next_item_id == item_id:
		problems.append("next_item_id darf nicht die Essenz selbst sein.")
	for window_problem in get_tier_window().validate():
		problems.append("Tier-Fenster (reforge_*): %s" % window_problem)
	return problems
