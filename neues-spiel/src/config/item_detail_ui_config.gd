class_name ItemDetailUiConfig
extends Resource
## Die Texte des Detail-Fensters eines Items (`ItemDetailPanel`, früher das Detail-Fenster; das
## Verbessern ist mit dem Item-Umbau entfallen, PRD Item-Affixe 5): Titel, Hinweis ohne Wahl,
## Überschriften und die Rückfrage des Zerstörens. Die Texte von Einschmelzen und Verkaufen stehen
## in `SalvageUiConfig` und `SaleUiConfig`, Farben und Abstände im Theme.

@export_group("Fenster")
## Titel des Fensters.
@export var panel_title: String = "Item"
## Hinweis, solange kein Item gewählt ist.
@export var no_selection: String = "Rechtsklick auf ein Item zeigt seine Details."

@export_group("Layout")
## Breite des Fensters in Pixeln der Basisauflösung 1920x1080.
@export var panel_width_px: int = 340

@export_group("Werte")
## Überschrift über den Werten des Items (angezeigt in Großbuchstaben).
@export var stats_heading: String = "Werte"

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
		"stats_heading": stats_heading,
		"destroy_button": destroy_button,
		"destroy_confirm_button": destroy_confirm_button,
		"destroy_cancel_button": destroy_cancel_button,
		"rune_heading": rune_heading,
		"more_actions_heading": more_actions_heading,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	if destroy_confirm_format.count("%s") != 1:
		problems.append('destroy_confirm_format braucht einmal "%s" (den Namen des Items).')
	return problems
