class_name ShopInfoConfig
extends Resource
## Die Texte der Seite „Gold und Shop“ im Regeln-Fenster (Regel 12, PRD Gold 4). Die Zahlen kommen
## aus `GoldConfig`, `ShopConfig` und `ActiveGridGrowthConfig`.

@export_group("Gold")
## Ein Goldbetrag; Platzhalter `{gold}`.
@export var gold_format: String = "{gold} Gold"
## Überschrift der Regeln.
@export var gold_heading: String = "Gold"
## Die Regeln, eine Zeile je Eintrag.
@export var gold_lines: Array[String] = [
	"Gold gibt es fürs Verkaufen, ab und zu liegt es in Truhen.",
	"Verkaufen geht mit Ausrüstung, Schmuck und Rahmen aus Lager und Taschen.",
	"Nicht verkäuflich: Stücke im aktiven Raster und Stücke mit geprägtem Relikt.",
	"Verkaufen ist endgültig. Ein Stück bringt Gold oder, beim Einschmelzen, eine Essenz.",
]
## Überschrift der Werte.
@export var value_heading: String = "Verkaufswert"
## Wert je Material im Rezept; Platzhalter `{name}` und `{gold}`.
@export var material_format: String = "Je {name} im Rezept: {gold}"
## Wert von Beute ohne Rezept; Platzhalter `{names}` und `{gold}`.
@export var loot_format: String = "Je Stück {names}: {gold}"
## Trenner zwischen den Namen der Beute.
@export var name_separator: String = ", "
## Faktor einer Qualität; Platzhalter `{quality}` und `{factor}`.
@export var factor_format: String = "{quality}: × {factor}"

@export_group("Shop")
## Überschrift der Waren.
@export var offers_heading: String = "Shop"
## Eine Ware; Platzhalter `{count}`, `{name}` und `{gold}`.
@export var offer_format: String = "{count}× {name}: {gold}"
## Eine Ware mit Grenze; Platzhalter `{count}`, `{name}`, `{gold}` und `{limit}`.
@export var offer_limit_format: String = "{count}× {name}: {gold} (höchstens {limit} im Besitz)"

@export_group("Platz")
## Überschrift der Ausbauten.
@export var space_heading: String = "Mehr Platz"
## Ausbau des Lagers; Platzhalter `{levels}`.
@export var storage_format: String = "Lager: {levels}"
## Eine Stufe des Lagers; Platzhalter `{width}`, `{height}` und `{gold}`.
@export var storage_level_format: String = "{width} × {height} für {gold}"
## Ausbau einer Tasche; Platzhalter `{rows}` und `{prices}`.
@export var bag_format: String = "Tasche: je Stufe +{rows} Zeile innen. Preise in Gold: {prices}"
## Abweichender Preis einer Tasche; Platzhalter `{name}` und `{percent}`.
@export var bag_factor_format: String = "{name}: {percent} % des Preises"
## Trenner zwischen den Preisen.
@export var price_separator: String = " / "
## Ziel des aktiven Rasters; Platzhalter `{rows}`, `{bosses}` und `{conditions}`.
@export var active_grid_format: String = (
	"Aktives Raster: +{rows} Zeile für Siege" + " über {bosses} ({conditions})"
)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"gold_format": ["gold"],
		"gold_heading": [],
		"value_heading": [],
		"material_format": ["name", "gold"],
		"loot_format": ["names", "gold"],
		"factor_format": ["quality", "factor"],
		"offers_heading": [],
		"offer_format": ["count", "name", "gold"],
		"offer_limit_format": ["count", "name", "gold", "limit"],
		"space_heading": [],
		"storage_format": ["levels"],
		"storage_level_format": ["width", "height", "gold"],
		"bag_format": ["rows", "prices"],
		"bag_factor_format": ["name", "percent"],
		"active_grid_format": ["rows", "bosses", "conditions"],
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, str(get(template_name)), templates[template_name]
			)
		)
	if gold_lines.is_empty():
		problems.append("gold_lines braucht mindestens eine Zeile.")
	return problems
