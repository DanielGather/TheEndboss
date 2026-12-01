class_name SmelterUiConfig
extends Resource
## Die Texte des Schmelzofen-Fensters (PRD Inventar 5.2): Knöpfe, Infozeile, Regelzeile und die
## Kurzmeldungen. Wie viel Erz ein Barren kostet und was die Glutkohle bringt, steht in den
## Rezepten und der `SmelterConfig`; die Regelzeile setzt diese Zahlen nur in den Text ein.

@export_group("Knöpfe")
## Holt alles Erz aus Lager und Taschen in die Eingabe.
@export var fill_button_text: String = "Alles Erz einfüllen"
## Schmilzt einen Barren.
@export var smelt_one_button_text: String = "1 Barren"
## Hauptaktion: schmilzt, so viel der Inhalt des Ofens hergibt; `{ingots}` Barren.
@export var smelt_all_format: String = "Alles schmelzen · {ingots} Barren"
## Leert die Ausgabe in Taschen und Lager.
@export var empty_button_text: String = "Ausgabe → Lager"
## Tooltip des gesperrten Knopfs zum Leeren.
@export var output_empty_text: String = "Die Ausgabe ist leer"

@export_group("Zeilen")
## Infozeile mit dem Inhalt des Ofens; `{ore}` Erz, `{coal}` Kohle, `{ingots}` Barren, die sich
## daraus schmelzen ließen.
@export var info_format: String = "Im Ofen: {ore} Erz, {coal} Kohle → ergibt {ingots} Barren"
## Infozeile bei leerer Eingabe: der nächste Schritt.
@export var empty_hint_text: String = (
	"Der Ofen ist leer – „Alles Erz einfüllen“ holt dein Erz " + "aus Lager und Taschen."
)
## Graue Regelzeile; `{ore}` Erz je Barren (erstes Rezept), `{coal_ore}` Erz je Barren mit Kohle,
## `{coal}` Kohle je Barren.
@export var rule_format: String = (
	"{ore} Erz = 1 Barren · mit Glutkohle nur {coal_ore} Erz " + "({coal} Kohle pro Barren)"
)

@export_group("Kurzmeldungen")
## Nach dem Einfüllen; `%d` Stück Erz.
@export var filled_format: String = "%d Erz eingefüllt"
## Nach dem Schmelzen; `%d` Barren.
@export var smelted_format: String = "%d Barren geschmolzen"
## Nach dem Leeren der Ausgabe; `%d` Barren.
@export var emptied_format: String = "%d Barren ins Lager"
## Wenn das Schmelzen aufhörte, weil die Ausgabe voll war.
@export var output_full_text: String = "Ausgabe voll – erst leeren"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text gesetzt mit seinen Platzhaltern.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var texts: Dictionary[String, String] = {
		"fill_button_text": fill_button_text,
		"smelt_one_button_text": smelt_one_button_text,
		"smelt_all_format": smelt_all_format,
		"empty_button_text": empty_button_text,
		"output_empty_text": output_empty_text,
		"info_format": info_format,
		"empty_hint_text": empty_hint_text,
		"rule_format": rule_format,
		"filled_format": filled_format,
		"smelted_format": smelted_format,
		"emptied_format": emptied_format,
		"output_full_text": output_full_text,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	_append_placeholder_problems(
		problems, "info_format", info_format, ["{ore}", "{coal}", "{ingots}"]
	)
	_append_placeholder_problems(problems, "smelt_all_format", smelt_all_format, ["{ingots}"])
	_append_placeholder_problems(
		problems, "rule_format", rule_format, ["{ore}", "{coal_ore}", "{coal}"]
	)
	for format_name: String in ["filled_format", "smelted_format", "emptied_format"]:
		if not String(get(format_name)).contains("%d"):
			problems.append('%s braucht den Platzhalter "%%d" (die Menge).' % format_name)
	return problems


func _append_placeholder_problems(
	problems: Array[String], text_name: String, text: String, placeholders: Array[String]
) -> void:
	for placeholder in placeholders:
		if not text.contains(placeholder):
			problems.append("%s braucht den Platzhalter %s." % [text_name, placeholder])
