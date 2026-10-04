class_name UpgradeUiConfig
extends Resource
## Die Texte des Verbessern-Fensters (`GRID_UPGRADE_UI` in inventoryGridUi.config.ts in
## TheIdle). Die Referenz hat dort zwei Texte (`noSelectionText`, `upgradeButton`); die übrigen
## schreibt sie fest in `UpgradePanel.tsx` ("Verbessern", "Nicht verbesserbar", "Stufe N / M",
## "Nächste Stufe", "Kosten", "Höchste Stufe erreicht."), hier stehen alle an einer Stelle. Die
## Meldung, warum ein Verbessern nicht geht (`ITEM_UPGRADE_*`), kommt wie in der Referenz aus der
## Domain (`plan_item_upgrade`) und steht nicht hier.
##
## Kosten, Stufenzahl und Stärke je Stufe stehen in der `ItemUpgradeConfig`, Farbe und Größe der
## Stufenmarke am Item in der `InventoryGridUiConfig`, Farben und Abstände im Theme.

@export_group("Fenster")
## Titel des Fensters (`Panel title="Verbessern"`).
@export var panel_title: String = "Verbessern"
## Hinweis, solange kein Item gewählt ist (`noSelectionText`).
@export var no_selection: String = "Rechtsklick auf ein Item, um es zu verbessern."

@export_group("Stufe")
## Aktuelle Stufe; zuerst `%d` (Stufe), dann `%d` (Zahl der Stufen).
@export var level_format: String = "Stufe %d / %d"
## Wird hinter die Stufe gehängt, sobald das Item verbessert wurde; `%s` ist der Gesamtbonus in
## Prozent (z. B. "5" oder "7.5").
@export var level_bonus_format: String = " · +%s %% auf alle Werte"
## Text, wenn das Item keine Stufen hat.
@export var not_upgradable: String = "Nicht verbesserbar"
## Text, wenn alle Stufen erreicht sind.
@export var max_level_reached: String = "Höchste Stufe erreicht."

@export_group("Nächste Stufe")
## Überschrift über den Werten der nächsten Stufe; zuerst `%s` (Zuwachs dieser Stufe in Prozent),
## dann `%s` (Gesamtbonus danach in Prozent).
@export var next_step_format: String = "Nächste Stufe: +%s %% (gesamt +%s %%)"
## Überschrift über den Kosten (angezeigt in Großbuchstaben).
@export var cost_heading: String = "Kosten"
## Eine Kostenzeile; zuerst `%s` (Name des Materials), dann `%d` (vorhandene Menge) und `%d` (nötige
## Menge).
@export var cost_format: String = "%s: %d / %d"
## Beschriftung des Knopfs (`upgradeButton`).
@export var upgrade_button: String = "Verbessern"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und jede Vorlage hat
## die Platzhalter, die der Code einsetzt, in der richtigen Reihenfolge (ein falscher Platzhalter
## bricht erst beim Einsetzen).
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"panel_title": panel_title,
		"no_selection": no_selection,
		"not_upgradable": not_upgradable,
		"max_level_reached": max_level_reached,
		"cost_heading": cost_heading,
		"upgrade_button": upgrade_button,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	if level_format.count("%d") != 2:
		problems.append('level_format braucht zweimal "%d" (Stufe, Zahl der Stufen).')
	if level_bonus_format.count("%s") != 1:
		problems.append('level_bonus_format braucht einmal "%s" (den Gesamtbonus).')
	if next_step_format.count("%s") != 2:
		problems.append('next_step_format braucht zweimal "%s" (Zuwachs, Gesamtbonus).')
	if not _is_cost_format_valid():
		problems.append(
			'cost_format braucht erst "%s" (Material), dann zweimal "%d" (vorhanden, nötig).'
		)
	return problems


func _is_cost_format_valid() -> bool:
	var name_position := cost_format.find("%s")
	var first_quantity_position := cost_format.find("%d")
	return (
		cost_format.count("%s") == 1
		and cost_format.count("%d") == 2
		and name_position < first_quantity_position
	)
