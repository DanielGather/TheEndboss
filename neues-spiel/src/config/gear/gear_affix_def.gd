@abstract class_name GearAffixDef
extends Resource
## Ein Affix der Ausrüstung (PRD Item-Affixe 4.4): ein Wert, den ein Stück als Grundwert oder als
## einer seiner zwei Affixe tragen kann. Je Träger gibt es eine Unterklasse (Charakterwert, Schaden
## je Tag, Schaden je Zielart, Tempo, Stückzahl); die Werte stehen in der Einheit des Trägers, siehe
## dort. Ein Affix mit Tiers hat sechs Bereiche, T1 ist der beste und T6 der schlechteste; im
## Bereich seines Tiers wird gewürfelt. Die `id` steht im Spielstand und ändert sich nie.

## So viele Tiers hat ein Affix mit Tiers.
const TIER_COUNT: int = 6

@export_group("Anzeige")
## Eindeutige ID über alle Affixe; steht im Spielstand.
@export var id: StringName = &""
## Name des Affixes in Listen, z. B. "Frostschaden".
@export var display_name: String = ""
## Zeile im Infokasten eines Stücks. `{w}` wird durch den Wert ersetzt, z. B. "+{w} % Frostschaden".
@export var description: String = ""

@export_group("Tiers")
## Kleinster Wert je Tier in der Einheit des Trägers, Index 0 = T1 (bester) bis Index 5 = T6. Leer
## bei einem Affix ohne Tiers. Lesen über `get_tier_range`.
@export var tier_min_values: Array[float] = []
## Größter Wert je Tier, gleiche Reihenfolge wie `tier_min_values`.
@export var tier_max_values: Array[float] = []
## Rundung des gewürfelten Werts (1 = ganze Zahlen, 0,001 = Zehntelprozent bei Anteilen).
@export var step: float = 0.01


## Hat dieser Affix Tiers? Ein Stückzahl-Affix hat keine.
func has_tiers() -> bool:
	return true


## Der Bereich eines Tiers (x = kleinster, y = größter Wert); `tier` von 1 (bester) bis 6. Ohne
## diesen Tier `Vector2.ZERO`.
func get_tier_range(tier: int) -> Vector2:
	var index := tier - 1
	if index < 0 or index >= tier_min_values.size() or index >= tier_max_values.size():
		return Vector2.ZERO
	return Vector2(tier_min_values[index], tier_max_values[index])


## Der größte Wert, den der Träger annimmt (`INF` = keine Grenze).
func get_value_limit() -> float:
	return INF


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id == &"":
		problems.append("id darf nicht leer sein.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	problems.append_array(ConfigChecks.find_template_problems("description", description, ["w"]))
	problems.append_array(ConfigChecks.find_positive_problems("step", step))
	if has_tiers():
		problems.append_array(_find_tier_problems())
	return problems


func _find_tier_problems() -> Array[String]:
	var problems: Array[String] = []
	for list_name: String in ["tier_min_values", "tier_max_values"]:
		var values: Array[float] = get(list_name)
		if values.size() != TIER_COUNT:
			problems.append(
				"%s braucht %d Werte (hat %d)." % [list_name, TIER_COUNT, values.size()]
			)
	if not problems.is_empty():
		return problems

	for tier in range(1, TIER_COUNT + 1):
		var tier_range := get_tier_range(tier)
		if not is_finite(tier_range.x) or not is_finite(tier_range.y) or tier_range.x <= 0.0:
			problems.append("T%d: Die Werte müssen endlich und größer als 0 sein." % tier)
		if tier_range.x > tier_range.y:
			problems.append(
				(
					"T%d: Kleinstwert (%s) liegt über dem Größtwert (%s)."
					% [tier, tier_min_values[tier - 1], tier_max_values[tier - 1]]
				)
			)
		if tier_max_values[tier - 1] > get_value_limit():
			problems.append(
				(
					"T%d: Größtwert (%s) liegt über %s."
					% [tier, tier_max_values[tier - 1], get_value_limit()]
				)
			)
		if tier == TIER_COUNT:
			continue
		var weaker := get_tier_range(tier + 1)
		if tier_range.x < weaker.x or tier_range.y < weaker.y:
			problems.append("T%d darf nicht schwächer sein als T%d." % [tier, tier + 1])
	return problems
