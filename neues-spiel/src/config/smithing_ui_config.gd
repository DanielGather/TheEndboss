class_name SmithingUiConfig
extends Resource
## Die Texte des Schmiede-Fensters (`SMITHING_TEXT_UI` in smithingUi.config.ts in TheIdle). Die
## Referenz hat dort drei Texte (`nothingSelected`, `noStats`, `craftButton`); die übrigen Texte
## (Titel, Überschriften, "Schmiede-Level N", "Belohnung: +N XP") schreibt sie fest in
## `SmithingPanel.tsx` und `RecipeDetail.tsx`, hier stehen alle an einer Stelle. Die Meldungen
## unter dem Herstellen-Knopf (Level zu niedrig, Material fehlt, Lager voll) kommen wie in der
## Referenz aus der Domain (`plan_smithing_craft`, Fehlercodes `SMITHING_*`).
##
## Rezepte (Level, XP, Material) stehen in den Rezept-Configs, die Werte der Ausrüstung am Item,
## Symbolgrößen in `RecipeUiConfig`, Farben und Abstände im Theme.

@export_group("Fenster")
## Titel des Fensters.
@export var panel_title: String = "Schmiede"
## Name des Skills im Abzeichen oben im Fenster.
@export var skill_name: String = "Schmiede"
## Hinweis, solange noch kein Spielstand geladen ist.
@export var not_loaded: String = "Der Spielstand ist noch nicht geladen."
## Hinweis, solange kein Rezept gewählt ist (`nothingSelected`).
@export var nothing_selected := "Wähle links ein Item aus, um Werte und Materialien zu sehen."

@export_group("Detail")
## Überschrift über den Werten des Ergebnis-Items (angezeigt in Großbuchstaben).
@export var stats_heading: String = "Werte"
## Text, wenn das Ergebnis-Item keinen Wert ungleich 0 hat (`noStats`).
@export var no_stats: String = "Keine Werte"
## Überschrift über dem benötigten Material (angezeigt in Großbuchstaben).
@export var materials_heading: String = "Materialien"
## Benötigtes Schmiede-Level; `%d` ist das Level.
@export var level_format: String = "Schmiede-Level %d"
## Belohnung; `%d` sind die XP.
@export var reward_format: String = "Belohnung: +%d XP"
## Beschriftung des Knopfs (`craftButton`).
@export var craft_button: String = "Herstellen"
## Meldung nach dem Herstellen; zuerst `%s` (Name des Stücks), dann `%d` (XP).
@export var crafted_format: String = "%s hergestellt, +%d XP."


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und jede Vorlage hat
## die Platzhalter, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"panel_title": panel_title,
		"skill_name": skill_name,
		"not_loaded": not_loaded,
		"nothing_selected": nothing_selected,
		"stats_heading": stats_heading,
		"no_stats": no_stats,
		"materials_heading": materials_heading,
		"craft_button": craft_button,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	if not level_format.contains("%d"):
		problems.append('level_format braucht den Platzhalter "%d" (das Level).')
	if not reward_format.contains("%d"):
		problems.append('reward_format braucht den Platzhalter "%d" (die XP).')
	var name_position := crafted_format.find("%s")
	var xp_position := crafted_format.find("%d")
	if name_position == -1 or xp_position == -1 or name_position > xp_position:
		problems.append('crafted_format braucht erst "%s" (Name) und danach "%d" (XP).')
	return problems
