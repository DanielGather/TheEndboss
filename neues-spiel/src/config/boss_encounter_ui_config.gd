class_name BossEncounterUiConfig
extends Resource
## Die Texte des Boss-Kampfes (Hinweistext in BossMinigamePanel.tsx, Ergebnis in
## BossArenaScreen.tsx, Beute-Auswahl in BossLootChoice.tsx in TheIdle). Die Referenz schreibt sie
## fest in die Komponenten, hier stehen alle an einer Stelle. Die Meldung bei vollem Lager kommt wie
## in der Referenz aus der Domain (`plan_boss_loot_claim`, BOSS_LOOT_NO_STORAGE_SPACE) und steht
## nicht hier.
##
## Der Hinweistext nennt die Tasten nicht fest: `InputActionText` setzt sie aus der InputMap ein
## (Regel 3). Er ist gegenüber der Referenz korrigiert (Beschluss 13): Dort steht "Linksklick oder
## Leertaste zum Werfen", im Code feuert aber nur der Linksklick (gehalten: Dauerfeuer), die
## Leertaste ist Blink; den Knopf zum Werfen auf dem Bildschirm gibt es nicht mehr.

@export_group("Hinweis")
## Der Hinweistext im Kampf; vier `%s` in dieser Reihenfolge: die Tasten zum Bewegen, zum Feuerball,
## zu Blink und zum Verlassen.
@export var hint_format: String = (
	"Bewegen: %s  ·  Zielen: Maus  ·  Feuerball: %s (halten: Dauerfeuer)"
	+ "  ·  Blink: %s (in Laufrichtung)  ·  Verlassen: %s"
)

@export_group("Pause")
## Überschrift des Pausenmenüs.
@export var pause_title: String = "Pause"
## Knopf: den Kampf fortsetzen.
@export var resume_button: String = "Weiterspielen"
## Knopf: den Kampf aufgeben (zählt als Niederlage).
@export var forfeit_button: String = "Aufgeben"

@export_group("Ergebnis")
## Der Name des Boss im Siegtext.
@export var boss_name: String = "Warlock"
## Überschrift nach einem Sieg.
@export var victory_title: String = "Sieg!"
## Siegtext; `%s` ist der Name des Boss.
@export var victory_format: String = "%s ist besiegt."
## Überschrift nach einer Niederlage.
@export var defeat_title: String = "Niederlage"
## Text nach einer Niederlage.
@export var defeat_text: String = "Versuch es erneut."
## Knopf: ein neuer Kampf.
@export var retry_button: String = "Wiederholen"
## Knopf: zurück zur Hauptszene.
@export var back_button: String = "Zurück"

@export_group("Beute")
## Kantenlänge des Symbols auf einer Karte, in Pixeln der Basisauflösung. Die Referenz hat 40
## (`size={40}` in BossLootChoice.tsx); die Oberfläche hier ist größer als dort (Schrift 24 statt
## 16 px), das Symbol wächst mit.
@export var loot_icon_size_px: int = 60
## Aufforderung über den angebotenen Items.
@export var loot_prompt: String = "Wähle eine Beute:"
## Beschriftung des Knopfes unter jedem angebotenen Item.
@export var choose_button: String = "Auswählen"
## Meldung nach dem Abholen; `%s` ist der Name des Items.
@export var claimed_format: String = "%s liegt jetzt im Lager."
## Zusatz unter der Fehlermeldung (z. B. volles Lager): Die Auswahl bleibt offen, geht aber mit dem
## Verlassen des Bildschirms verloren.
@export var claim_failed_note := "Die Beute bleibt offen, bis du diesen Bildschirm verlässt."


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und jede Vorlage hat
## die Platzhalter, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"pause_title": pause_title,
		"resume_button": resume_button,
		"forfeit_button": forfeit_button,
		"boss_name": boss_name,
		"victory_title": victory_title,
		"defeat_title": defeat_title,
		"defeat_text": defeat_text,
		"retry_button": retry_button,
		"back_button": back_button,
		"loot_prompt": loot_prompt,
		"choose_button": choose_button,
		"claim_failed_note": claim_failed_note,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	if loot_icon_size_px <= 0:
		problems.append("loot_icon_size_px muss größer als 0 sein (ist %d)." % loot_icon_size_px)
	if victory_format.count("%s") != 1:
		problems.append('victory_format braucht genau einen Platzhalter "%s" (der Boss).')
	if claimed_format.count("%s") != 1:
		problems.append('claimed_format braucht genau einen Platzhalter "%s" (das Item).')
	if hint_format.count("%s") != 4:
		problems.append(
			'hint_format braucht vier Platzhalter "%s" (Bewegen, Feuerball, Blink, Verlassen).'
		)
	return problems
