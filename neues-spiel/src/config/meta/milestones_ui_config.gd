class_name MilestonesUiConfig
extends Resource
## Texte und Maße des Profil-Reiters „Meilensteine“ und der Reiter des Profils (PRD
## Account-Meilensteine 6.1). Platzhalter in geschweiften Klammern; `validate()` prüft sie.

@export_group("Reiter")
## Beschriftung des ersten Reiters (Statistik und Reset-Knöpfe).
@export var overview_tab_text: String = "Übersicht"
## Beschriftung des Reiters der Meilensteine.
@export var milestones_tab_text: String = "Meilensteine"
## Beschriftung des Reiters des Passivbaums (Wunsch von Daniel vom 15.11.2026).
@export var passive_tree_tab_text: String = "Passivbaum"

@export_group("Kopf")
## Überschrift des Panels.
@export var title_text: String = "Meilensteine"
## Gesamt-Kills; Platzhalter `{kills}`.
@export var kills_format: String = "{kills} Gesamt-Kills"
## Weg zum nächsten Meilenstein; Platzhalter `{remaining}`, `{kills}` (Schwelle) und `{points}`.
@export var next_format: String = "Noch {remaining} Kills bis {kills} · Belohnung: {points}"
## Nach dem letzten Meilenstein.
@export var all_reached_text: String = "Alle Meilensteine erreicht"
## Freie Punkte; Platzhalter `{points}`.
@export var available_format: String = "Freie Punkte: {points}"
## Erklärung unter dem Kopf.
@export_multiline var hint_text: String = (
	"Jeder Kill zählt, egal mit welcher Fähigkeit. Punkte verteilst und tauschst du jederzeit"
	+ " kostenlos; sie wirken wie Ausrüstung, im Dungeon also gewichtet."
)

@export_group("Boni")
## Punkte in einem Bonus; Platzhalter `{points}`.
@export var invested_format: String = "Punkte: {points}"
## Der Bonus dieser Punkte; Platzhalter `{value}` (mit Vorzeichen und Einheit) und `{name}`.
@export var bonus_value_format: String = "{value} {name}"
## Beschriftung der Knöpfe.
@export var plus_text: String = "+"
@export var minus_text: String = "−"
## Tooltips der Knöpfe; Platzhalter `{name}`.
@export var plus_tooltip_format: String = "Einen Punkt in {name} legen"
@export var minus_tooltip_format: String = "Einen Punkt aus {name} zurücknehmen"
## Mindestgröße der Knöpfe (Trefferfläche) in Pixeln.
@export var button_min_size: Vector2 = Vector2(44.0, 44.0)
## Breite der Spalte mit dem Namen in Pixeln.
@export var name_min_width_px: float = 250.0

@export_group("Ergebnis-Bildschirm")
## Ein Meilenstein in diesem Lauf; Platzhalter `{kills}` (Schwelle) und `{points}` (frei).
@export
var result_single_format: String = "Meilenstein erreicht: {kills} Kills – freie Punkte: {points}"
## Mehrere Meilensteine; Platzhalter `{count}` und `{points}` (frei).
@export var result_multi_format: String = "{count} Meilensteine erreicht – freie Punkte: {points}"
## Der Knopf zum Profil-Reiter.
@export var to_milestones_button_text: String = "Zu den Meilensteinen"

@export_group("Dev-Werkzeuge")
## Wie viele Gesamt-Kills ein Klick auf den Dev-Knopf gutschreibt (mindestens 1). Beispiel: 1000.
@export var dev_kill_step: int = 1000
## Der Knopf, der Kills gutschreibt; Platzhalter `{kills}`.
@export var dev_add_kills_format: String = "Dev: +{kills} Kills"
## Der Knopf, der alle Punkte zurücknimmt.
@export var dev_withdraw_all_text: String = "Dev: alle Punkte zurück"
## Der Knopf, der den Fortschritt zurücksetzt.
@export var dev_reset_text: String = "Dev: zurücksetzen"

@export_group("Nächste Meilensteine")
## Überschrift der Liste.
@export var upcoming_heading: String = "Nächste Meilensteine"
## Wie viele kommende Meilensteine die Liste zeigt (mindestens 1). Beispiel: 5.
@export var upcoming_count: int = 5
## Eine Zeile; Platzhalter `{kills}` und `{points}` (Punkte der Belohnung).
@export var upcoming_format: String = "{kills} Kills → +{points}"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required: Dictionary[String, PackedStringArray] = {
		"overview_tab_text": PackedStringArray(),
		"milestones_tab_text": PackedStringArray(),
		"passive_tree_tab_text": PackedStringArray(),
		"title_text": PackedStringArray(),
		"kills_format": PackedStringArray(["kills"]),
		"next_format": PackedStringArray(["remaining", "kills", "points"]),
		"all_reached_text": PackedStringArray(),
		"available_format": PackedStringArray(["points"]),
		"invested_format": PackedStringArray(["points"]),
		"bonus_value_format": PackedStringArray(["value", "name"]),
		"plus_text": PackedStringArray(),
		"minus_text": PackedStringArray(),
		"plus_tooltip_format": PackedStringArray(["name"]),
		"minus_tooltip_format": PackedStringArray(["name"]),
		"upcoming_heading": PackedStringArray(),
		"upcoming_format": PackedStringArray(["kills", "points"]),
		"result_single_format": PackedStringArray(["kills", "points"]),
		"result_multi_format": PackedStringArray(["count", "points"]),
		"to_milestones_button_text": PackedStringArray(),
		"dev_add_kills_format": PackedStringArray(["kills"]),
		"dev_withdraw_all_text": PackedStringArray(),
		"dev_reset_text": PackedStringArray(),
	}
	for property_name in required:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required[property_name]
			)
		)
	if dev_kill_step < 1:
		problems.append("dev_kill_step muss mindestens 1 sein (ist %d)." % dev_kill_step)
	if upcoming_count < 1:
		problems.append("upcoming_count muss mindestens 1 sein (ist %d)." % upcoming_count)
	return problems
