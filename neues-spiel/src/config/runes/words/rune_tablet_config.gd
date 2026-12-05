class_name RuneTabletConfig
extends Resource
## Die Runentafel (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): ein Item, das beim Lesen ein
## zufälliges unbekanntes Runenwort verrät. Woher sie kommt (Gold-Truhen, erster Sieg über die
## Bosse in `first_victory_boss_ids`) und was der Spieler dazu liest. Hängt am Wort-Katalog
## (`RuneWordCatalog.tablet`).

@export_group("Item")
## Item-ID der Tafel; das Item selbst ist ein `StackableItemDef` in `GameContent.items`.
@export var item_id: String = "rune_tablet"
## Akzentfarbe der Tafel (Regel 14): altes Messing, abgesetzt vom Rot der Schwarzglut und den Farben
## der Runen: Knopf „Runentafel lesen“, Überschrift in der Beute des Bosses.
@export var accent_color: Color = Color(0.86, 0.68, 0.38)

@export_group("Quellen")
## Chance einer Gold-Truhe auf eine Tafel (0,05 = 5 %). Nur solange ein Wort unbekannt ist.
@export_range(0.0, 1.0, 0.001) var gold_chest_chance: float = 0.05
## Die Bosse, deren erster Sieg sicher eine Tafel gibt (Boss-IDs). Beispiel: "archivist".
@export var first_victory_boss_ids: PackedStringArray = PackedStringArray(["archivist"])

@export_group("Texte")
## Knopf im Runen-Fenster; {count} = Tafeln in Taschen und Lager.
@export var read_button_format: String = "Runentafel lesen ({count})"
## Tooltip des Knopfs.
@export var read_button_tooltip: String = (
	"Verrät ein zufälliges Runenwort, das du noch nicht kennst. "
	+ "Die Tafel wird dabei verbraucht."
)
## Hinweis nach dem Lesen; {name} = Name des Worts, {runes} = seine Runenfolge.
@export var revealed_format: String = "Die Runentafel verrät ein Runenwort: {name} – {runes}"
## Trenner zwischen den Runen der Folge.
@export var rune_separator: String = " → "
## Hinweis, wenn kein Wort mehr unbekannt ist (die Tafel bleibt).
@export
var nothing_to_reveal_text: String = "Du kennst schon alle Runenwörter. Die Tafel bleibt im Lager."
## Hinweis nach dem ersten Sieg über einen Boss aus `first_victory_boss_ids`; {name} = Name der
## Tafel.
@export var granted_format: String = (
	"Neu: {name}. Sie liegt in einer Tasche oder im Lager; " + "lies sie im Runen-Fenster."
)
## Zeile in den Infos der Gold-Truhen (Seite „Beute“); {percent} = Chance, {name} = Name der Tafel.
@export var info_chest_format: String = (
	"Mit {percent} % liegt eine {name} dabei, " + "solange du ein Runenwort noch nicht kennst."
)
## Überschrift in der Beute eines Bosses aus `first_victory_boss_ids` („i“ der Boss-Auswahl).
@export var info_boss_heading: String = "Runentafel"
## Zeile darunter; {name} = Name der Tafel.
@export var info_boss_format: String = (
	"Beim ersten Sieg sicher eine {name}. " + "Sie verrät ein Runenwort, das du noch nicht kennst."
)
## Derselbe Hinweis, wenn kein Platz war; sie kommt beim nächsten Boss-Kampf oder Spielstart.
@export var waiting_format: String = (
	"{name} wartet: In Taschen und Lager ist kein Platz. Mach Platz, dann kommt sie nach dem "
	+ "nächsten Boss-Kampf oder beim nächsten Spielstart."
)


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob es das Item gibt, prüft der Test der
## Config gegen `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id fehlt.")
	problems.append_array(
		ConfigChecks.find_range_problems("gold_chest_chance", gold_chest_chance, 0.0, 1.0)
	)
	for boss_id in first_victory_boss_ids:
		if boss_id.strip_edges().is_empty():
			problems.append("first_victory_boss_ids enthält eine leere ID.")
	var placeholders: Dictionary[String, PackedStringArray] = {
		"read_button_format": PackedStringArray(["count"]),
		"read_button_tooltip": PackedStringArray([]),
		"revealed_format": PackedStringArray(["name", "runes"]),
		"rune_separator": PackedStringArray([]),
		"nothing_to_reveal_text": PackedStringArray([]),
		"granted_format": PackedStringArray(["name"]),
		"waiting_format": PackedStringArray(["name"]),
		"info_chest_format": PackedStringArray(["percent", "name"]),
		"info_boss_heading": PackedStringArray([]),
		"info_boss_format": PackedStringArray(["name"]),
	}
	for property_name in placeholders:
		var template: String = get(property_name)
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, template, placeholders[property_name]
			)
		)
	return problems
