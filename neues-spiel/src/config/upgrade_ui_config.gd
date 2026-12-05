class_name UpgradeUiConfig
extends Resource
## Die Texte des Verbessern-Fensters (`GRID_UPGRADE_UI` in inventoryGridUi.config.ts in
## TheIdle). Die Referenz hat dort zwei Texte (`noSelectionText`, `upgradeButton`); die übrigen
## schreibt sie fest in `UpgradePanel.tsx` ("Verbessern", "Nicht verbesserbar", "Stufe N / M",
## "Nächste Stufe", "Kosten", "Höchste Stufe erreicht."), hier stehen alle an einer Stelle. Die
## Meldung, warum ein Verbessern nicht geht (`ITEM_UPGRADE_*`), kommt wie in der Referenz aus der
## Domain (`plan_item_upgrade`) und steht nicht hier.
##
## Die Kostenzeilen (Material, vorhanden / nötig) zeigt der Baustein `RecipeMaterials` der
## Rezept-Fenster. Kosten, Stufenzahl und Stärke je Stufe stehen in der `ItemUpgradeConfig`, Farbe
## und Größe der Stufenmarke am Item in der `InventoryGridUiConfig`, Farben und Abstände im Theme.

@export_group("Fenster")
## Titel des Fensters (`Panel title="Verbessern"`).
@export var panel_title: String = "Verbessern"
## Hinweis, solange kein Item gewählt ist (`noSelectionText`).
@export var no_selection: String = "Rechtsklick auf ein Item, um es zu verbessern."

@export_group("Layout")
## Breite des Fensters in Pixeln der Basisauflösung 1920x1080 (`.character-screen__upgrade` in
## index.css: 240 px, höchstens 340 px).
@export var panel_width_px: int = 340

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
## Marke einer erreichten Stufe hinter „Stufe x / y“ (eine je Stufe).
@export var level_pip_filled: String = "●"
## Marke einer offenen Stufe.
@export var level_pip_empty: String = "○"

@export_group("Werte")
## Überschrift über den Werten, wenn es keine nächste Stufe gibt (Höchststufe erreicht oder nicht
## verbesserbar): Dann stehen darunter die aktuellen Werte des Items (angezeigt in Großbuchstaben).
@export var current_stats_heading: String = "Aktuelle Werte"

@export_group("Nächste Stufe")
## Überschrift über den Werten der nächsten Stufe; zuerst `%s` (Zuwachs dieser Stufe in Prozent),
## dann `%s` (Gesamtbonus danach in Prozent).
@export var next_step_format: String = "Nächste Stufe: +%s %% (gesamt +%s %%)"
## Ein Wert vor und nach der nächsten Stufe (PRD GUI-Untermenüs P1); Platzhalter {before}, {after}.
@export var stat_change_format: String = "{before} → {after}"
## Überschrift über den Kosten (angezeigt in Großbuchstaben).
@export var cost_heading: String = "Kosten"
## Menge einer Zutat der Kosten; Platzhalter {needed} (nötig), {available} (vorhanden).
@export var cost_amount_format: String = "{needed} nötig · {available} da"
## Beschriftung des Knopfs (`upgradeButton`).
@export var upgrade_button: String = "Verbessern"

@export_group("Gliederung")
## Überschrift über den Runenplätzen eines Stabs (angezeigt in Großbuchstaben).
@export var rune_heading: String = "Runen"
## Überschrift über Einschmelzen, Verkaufen und Zerstören (angezeigt in Großbuchstaben).
@export var more_actions_heading: String = "Weitere Aktionen"

@export_group("Zerstören")
## Knopf, der das gewählte Item wegwerfen will (fragt erst nach).
@export var destroy_button: String = "Zerstören"
## Rückfrage vor dem Zerstören; `%s` ist der Name des Items.
@export var destroy_confirm_format: String = "%s wirklich zerstören? Das ist endgültig."
## Zusatz der Rückfrage, wenn das Item geprägte Relikte trägt (PRD_Sockel_Praegen 6.4);
## Platzhalter `{count}`.
@export var destroy_relics_warning_format := "Trägt {count} Relikte, die mit zerstört werden."
## Derselbe Zusatz für genau ein Relikt; Platzhalter `{count}`.
@export
var destroy_relics_warning_one_format: String = "Trägt {count} Relikt, das mit zerstört wird."
## Knopf der Rückfrage, der das Item endgültig zerstört.
@export var destroy_confirm_button: String = "Ja, zerstören"
## Knopf der Rückfrage, der es doch behält.
@export var destroy_cancel_button: String = "Abbrechen"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und jede Vorlage hat
## die Platzhalter, die der Code einsetzt, in der richtigen Reihenfolge (ein falscher Platzhalter
## bricht erst beim Einsetzen).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if panel_width_px <= 0:
		problems.append("panel_width_px muss größer als 0 sein (ist %d)." % panel_width_px)

	var plain_texts: Dictionary[String, String] = {
		"panel_title": panel_title,
		"no_selection": no_selection,
		"not_upgradable": not_upgradable,
		"max_level_reached": max_level_reached,
		"current_stats_heading": current_stats_heading,
		"cost_heading": cost_heading,
		"upgrade_button": upgrade_button,
		"destroy_button": destroy_button,
		"destroy_confirm_button": destroy_confirm_button,
		"destroy_cancel_button": destroy_cancel_button,
		"level_pip_filled": level_pip_filled,
		"level_pip_empty": level_pip_empty,
		"rune_heading": rune_heading,
		"more_actions_heading": more_actions_heading,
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
	problems.append_array(
		ConfigChecks.find_template_problems(
			"stat_change_format", stat_change_format, PackedStringArray(["before", "after"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"cost_amount_format", cost_amount_format, PackedStringArray(["needed", "available"])
		)
	)
	if destroy_confirm_format.count("%s") != 1:
		problems.append('destroy_confirm_format braucht einmal "%s" (den Namen des Items).')
	return problems
