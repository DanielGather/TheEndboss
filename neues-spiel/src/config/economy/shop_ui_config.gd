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
## Reiter zum Vergrößern von Taschen und Lager.
@export var space_tab: String = "Platz"
## Akzentfarbe (Regel 14): Strich unter dem Reiter und Preise, mindestens 4,5 : 1 zum Hintergrund.
@export var accent_color: Color = Color("f2b84b")
## Satz über den Waren (Reiter Kaufen).
@export
var buy_intro: String = "Kaufe Taschen, Lauf-Hilfen und Starter-Runen; mehr Runen im Dungeon."
## Satz über dem Verkaufen (Reiter Verkaufen).
@export var sell_intro: String = "Verkaufe viele Stücke auf einmal; die Vorschau zeigt den Erlös."

@export_group("Kategorien")
## Reiter der Taschen in der Kategorie-Leiste.
@export var bags_heading: String = "Taschen"
## Reiter der Verbrauchsgüter.
@export var run_heading: String = "Verbrauchsgüter"
## Reiter der Materialien (früher Zusätze für die Schmiede).
@export var forge_heading: String = "Materialien"
## Reiter der Runen.
@export var skills_heading: String = "Runen"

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
@export var buy_button_format: String = "Kaufen · {gold}"
## Plakette mit der Stufe einer Rune hinter ihrem Namen; Platzhalter `{level}`.
@export var level_badge_format: String = "Stufe {level}"
## Text im gesperrten Knopf, wenn Gold fehlt; Platzhalter `{gold}` (Betrag mit Einheit).
@export var missing_gold_format: String = "Es fehlen {gold}"
## Meldung nach dem Kauf; Platzhalter `{name}` und `{gold}`.
@export var done_format: String = "Gekauft: {name} (−{gold})"

@export_group("Platz")
## Satz über den Ausbauten.
@export var space_intro: String = "Mehr Zeilen innen; außen bleibt eine Tasche gleich groß."
## Name des Lagers.
@export var storage_name: String = "Lager"
## Stufe eines Ausbaus; Platzhalter `{level}` und `{max}`.
@export var space_level_format: String = "Ausbau {level} / {max}"
## Größe vor und nach der nächsten Stufe; Platzhalter `{width}`, `{height}` und `{next}`.
@export var space_size_format: String = "{width} × {height} → {next_width} × {next_height} Felder"
## Größe eines voll ausgebauten Containers; Platzhalter `{width}` und `{height}`.
@export var space_full_format: String = "{width} × {height} Felder"
## Knopf; Platzhalter `{gold}` (Preis mit Einheit).
@export var space_button_format: String = "Ausbauen · {gold}"
## Knopf eines voll ausgebauten Containers.
@export var space_full_button: String = "Voll ausgebaut"
## Meldung nach dem Ausbau; Platzhalter `{name}` und `{gold}`.
@export var space_done_format: String = "Vergrößert: {name} (−{gold})"

@export_group("Maße")
## Breite einer Kachel in Pixeln der Basisauflösung.
@export var card_width_px: int = 300
## Kantenlänge des Symbols einer Ware.
@export var icon_size_px: int = 48
## Breite des Bereichs Verkaufen.
@export var sell_width_px: int = 460
## Höchstens so viele Kacheln stehen in einer Gruppe nebeneinander; weitere rücken in die nächste
## Zeile, damit der Reiter auch in 1280 × 720 nicht über den Rand läuft (mindestens 1). Beispiel: 3.
@export var max_cards_per_row: int = 3


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"panel_title": [],
		"buy_tab": [],
		"sell_tab": [],
		"space_tab": [],
		"space_intro": [],
		"storage_name": [],
		"space_level_format": ["level", "max"],
		"space_size_format": ["width", "height", "next_width", "next_height"],
		"space_full_format": ["width", "height"],
		"space_button_format": ["gold"],
		"space_full_button": [],
		"space_done_format": ["name", "gold"],
		"buy_intro": [],
		"sell_intro": [],
		"bags_heading": [],
		"run_heading": [],
		"forge_heading": [],
		"skills_heading": [],
		"level_badge_format": ["level"],
		"missing_gold_format": ["gold"],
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
	for size_name: String in [
		"card_width_px", "icon_size_px", "sell_width_px", "max_cards_per_row"
	]:
		problems.append_array(ConfigChecks.find_positive_problems(size_name, get(size_name)))
	return problems
