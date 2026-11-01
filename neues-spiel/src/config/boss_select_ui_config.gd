class_name BossSelectUiConfig
extends Resource
## Die Texte der Boss-Auswahl (neu, ohne Vorbild in TheIdle, dort öffnet der Boss-Knopf den einen
## Kampf sofort). Die Namen der Bosse stehen bei den Bossen (`BossEncounterConfig.display_name`),
## nicht hier.

@export_group("Rahmen")
## Überschrift des Fensters.
@export var title: String = "Boss-Auswahl"
## Einleitung unter der Überschrift.
@export var intro: String = "Wähle einen Boss, gegen den du kämpfen willst."
## Hinweis, solange der Spielstand nicht geladen ist.
@export var not_loaded_text: String = "Der Spielstand ist noch nicht geladen."

@export_group("Boss")
## Zeile mit den bisherigen Kämpfen; zwei `%d` in dieser Reihenfolge: Versuche, Siege.
@export var record_format: String = "Versuche: %d  ·  Siege: %d"
## Bestzeit eines Bosses, hinter die Zeile mit den Kämpfen gehängt; ein `%s`: die Zeit als "m:ss".
@export var best_time_format: String = "Bestzeit: %s"
## Beschriftung des Knopfes, der den Kampf beginnt.
@export var fight_button: String = "Kampf beginnen"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und die Vorlage hat
## die Platzhalter, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"title": title,
		"intro": intro,
		"not_loaded_text": not_loaded_text,
		"fight_button": fight_button,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if record_format.count("%d") != 2:
		problems.append('record_format braucht zwei Platzhalter "%d" (Versuche, Siege).')
	if best_time_format.count("%s") != 1:
		problems.append('best_time_format braucht einen Platzhalter "%s" (die Zeit).')
	return problems
