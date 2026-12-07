class_name ForgeUiConfig
extends Resource
## Die Texte des Schmiede-Fensters (PRD Inventar 5.3): Knöpfe, Infozeile und Kurzmeldungen. Seit
## dem Item-Umbau (PRD Item-Affixe 5, 06.12.2026) ohne Rezepte, Zusätze und Chancen; die Texte der
## Werkbank stehen in der `WorkbenchUiConfig`.

@export_group("Knöpfe")
## Holt alle Barren aus Lager und Taschen in die Eingabe.
@export var fill_button_text: String = "Barren einfüllen"
## Räumt das Fertige ins Lager.
@export var empty_button_text: String = "Fertiges → Lager"
## Tooltip des gesperrten Knopfs zum Leeren.
@export var output_empty_text: String = "Das Fertig-Fach ist leer"
## Klappt die Fächer (Barren, Fertig) unter der Werkbank auf; sie sind anfangs zu.
@export var compartments_show_text: String = "Fächer zeigen"
## Klappt die Fächer wieder zu.
@export var compartments_hide_text: String = "Fächer ausblenden"

@export_group("Zeilen")
## Infozeile über den Fächern; `{ingots}` Barren in der Schmiede.
@export var stock_format: String = "In der Schmiede: {ingots} Barren"
## Infozeile, wenn keine Barren in der Schmiede liegen.
@export
var empty_hint_text: String = "Ausrüstung fällt im Dungeon. In der Werkbank schmiedest du sie um."

@export_group("Kurzmeldungen")
## Nach dem Einfüllen; `%d` Barren.
@export var filled_format: String = "%d Barren eingefüllt"
## Nach dem Leeren des Fertig-Fachs; `%d` Stück.
@export var emptied_format: String = "%d Stück ins Lager"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text gesetzt mit seinen Platzhaltern.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for text_name: String in [
		"fill_button_text",
		"empty_button_text",
		"output_empty_text",
		"compartments_show_text",
		"compartments_hide_text",
		"stock_format",
		"empty_hint_text",
		"filled_format",
		"emptied_format",
	]:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if not stock_format.contains("{ingots}"):
		problems.append("stock_format braucht den Platzhalter {ingots}.")
	for format_name: String in ["filled_format", "emptied_format"]:
		if not String(get(format_name)).contains("%d"):
			problems.append("%s braucht %%d." % format_name)
	return problems
