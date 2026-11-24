class_name ShopUiConfig
extends Resource
## Texte, Farbe und Maße der Shop-Seite (PRD Gold 4). Das Angebot steht in der `ShopConfig`.

@export_group("Seite")
## Überschrift der Seite.
@export var panel_title: String = "Shop"
## Reiter mit den Waren.
@export var buy_tab: String = "Kaufen"
## Reiter zum Verkaufen vieler Stücke.
@export var sell_tab: String = "Verkaufen"
## Akzentfarbe (Regel 14): Strich unter dem Reiter und Preise, mindestens 4,5 : 1 zum Hintergrund.
@export var accent_color: Color = Color("f2b84b")
## Satz über den Waren.
@export var buy_intro: String = "Verkaufe Ausrüstung für Gold und kaufe hier Nützliches."

@export_group("Ware")
## Name einer Ware mit mehreren Stück; Platzhalter `{count}` und `{name}`.
@export var quantity_format: String = "{count}× {name}"
## Innengröße einer Tasche; Platzhalter `{width}` und `{height}`.
@export var bag_format: String = "Innen {width}×{height} Felder."
## Wie viel man hat; Platzhalter `{owned}`.
@export var owned_format: String = "Im Besitz: {owned}"
## Wie viel man hat, mit Grenze; Platzhalter `{owned}` und `{limit}`.
@export var owned_limit_format: String = "Im Besitz: {owned} / {limit}"
## Knopf; Platzhalter `{gold}` (Preis mit Einheit).
@export var buy_button_format: String = "Kaufen ({gold})"
## Meldung nach dem Kauf; Platzhalter `{name}` und `{gold}`.
@export var done_format: String = "Gekauft: {name} (−{gold})"

@export_group("Maße")
## Breite einer Kachel in Pixeln der Basisauflösung.
@export var card_width_px: int = 300
## Kantenlänge des Symbols einer Ware.
@export var icon_size_px: int = 48
## Breite des Bereichs Verkaufen.
@export var sell_width_px: int = 460


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"panel_title": [],
		"buy_tab": [],
		"sell_tab": [],
		"buy_intro": [],
		"quantity_format": ["count", "name"],
		"bag_format": ["width", "height"],
		"owned_format": ["owned"],
		"owned_limit_format": ["owned", "limit"],
		"buy_button_format": ["gold"],
		"done_format": ["name", "gold"],
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, str(get(template_name)), templates[template_name]
			)
		)
	for size_name: String in ["card_width_px", "icon_size_px", "sell_width_px"]:
		problems.append_array(ConfigChecks.find_positive_problems(size_name, get(size_name)))
	return problems
