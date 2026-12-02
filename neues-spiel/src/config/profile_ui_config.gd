class_name ProfileUiConfig
extends Resource
## Die Texte der Profil-Seite (PRD GUI-Untermenüs P10): Kopfzeile, die Konto-Statistik in vier
## Gruppen und der Abschnitt „Zurücksetzen“ mit je einer Zeile Erklärung pro Knopf. Die Texte der
## Knöpfe und ihrer Rückfragen stehen in den Szenen der Knöpfe (`reset_progress_button.tscn`,
## `restart_progress_button.tscn`), die auch die Charakter-Seite nutzt.

## Wie viele Kacheln jede Gruppe hat, in der Reihenfolge von `group_headings`. Die Werte dazu
## liefert `AccountStatsPanel` in derselben Reihenfolge.
const GROUP_TILE_COUNTS: Array[int] = [4, 2, 3, 3]

@export_group("Kopfzeile")
## Überschrift der Seite (oben links, wie „Charakter“).
@export var page_title: String = "Profil"

@export_group("Konto-Statistik")
## Überschrift des Abschnitts mit den Kacheln.
@export var stats_title: String = "Konto-Statistik"
## Hinweis, solange kein Spielstand geladen ist.
@export var not_loaded_text: String = "Der Spielstand ist noch nicht geladen."
## Überschriften der Gruppen von links nach rechts (Anzahl wie `GROUP_TILE_COUNTS`).
@export var group_headings: Array[String] = ["Allgemein", "Bosse", "Dungeon", "Schatz-Goblins"]
## Beschriftungen aller Kacheln, Gruppe für Gruppe von oben nach unten: Allgemein (Gesamtlevel,
## Spielzeit, Schaden, hergestellte Ausrüstung), Bosse (Versuche, Siege), Dungeon (Kills, beste
## Laufzeit, meiste Kills in einem Lauf), Schatz-Goblins (gesehen, erlegt, entkommen).
@export var tile_labels: Array[String] = [
	"Gesamtlevel",
	"Gesamtspielzeit",
	"Schaden insgesamt",
	"Ausrüstung hergestellt",
	"Versuche",
	"Siege",
	"Kills",
	"Beste Laufzeit",
	"Meiste Kills in einem Lauf",
	"Gesehen",
	"Erlegt",
	"Entkommen",
]

@export_group("Zurücksetzen")
## Überschrift des Abschnitts am Ende der Seite.
@export var reset_section_title: String = "Zurücksetzen"
## Hinweis unter der Überschrift.
@export var reset_section_hint: String = "Diese Schritte lassen sich nicht rückgängig machen."
## Eine Zeile über „Fortschritt zurücksetzen“: was verloren geht und was bleibt
## (`GameState.reset_progress`; die Einstellungen liegen in einer eigenen Datei).
@export var reset_explanation: String = (
	"Löscht alles, auch Level, Passivbaum, Talente und die Konto-Statistik."
	+ " Nur die Einstellungen bleiben."
)
## Eine Zeile über „Neustart (Statistiken behalten)“: was verloren geht und was bleibt
## (`GameState.restart_keeping_records`; das Gesamtlevel kommt aus den Berufen und beginnt neu).
@export var restart_explanation: String = (
	"Löscht ebenso Inventar, Level, Passivbaum, Talente und Boss-Stufen. Die Konto-Statistik bleibt"
	+ " (außer dem Gesamtlevel), auch Versuche, Siege und Bestzeit je Boss."
)


## Prüft sich selbst (Regel 8): kein Text leer, Gruppen und Kacheln passen zu `GROUP_TILE_COUNTS`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var texts: Dictionary[String, String] = {
		"page_title": page_title,
		"stats_title": stats_title,
		"not_loaded_text": not_loaded_text,
		"reset_section_title": reset_section_title,
		"reset_section_hint": reset_section_hint,
		"reset_explanation": reset_explanation,
		"restart_explanation": restart_explanation,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s ist leer" % text_name)
	if group_headings.size() != GROUP_TILE_COUNTS.size():
		problems.append(
			(
				"group_headings hat %d Einträge statt %d"
				% [group_headings.size(), GROUP_TILE_COUNTS.size()]
			)
		)
	var tile_count := 0
	for group_tile_count in GROUP_TILE_COUNTS:
		tile_count += group_tile_count
	if tile_labels.size() != tile_count:
		problems.append("tile_labels hat %d Einträge statt %d" % [tile_labels.size(), tile_count])
	for label in group_headings + tile_labels:
		if label.strip_edges().is_empty():
			problems.append("Eine Überschrift oder Kachel-Beschriftung ist leer")
	return problems
