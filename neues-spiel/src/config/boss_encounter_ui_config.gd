class_name BossEncounterUiConfig
extends Resource
## Die Texte des Boss-Kampfes (Ergebnis in BossArenaScreen.tsx, Beute-Auswahl in
## BossLootChoice.tsx in TheIdle). Die Referenz schreibt sie fest in die Komponenten, hier stehen
## alle an einer Stelle. Die Meldung bei vollem Lager kommt wie in der Referenz aus der Domain
## (`plan_boss_loot_claim`, BOSS_LOOT_NO_STORAGE_SPACE) und steht nicht hier.
##
## Den Hinweistext der Referenz (BossMinigamePanel.tsx) gibt es nicht: Die Tasten nennt die
## Fähigkeitenleiste (`AbilityBarConfig`). Die Texte des Pausenmenüs stehen in der
## `PauseMenuUiConfig` (Boss-Kampf und Dungeon teilen das Menü).

@export_group("Ergebnis")
## Überschrift nach einem Sieg.
@export var victory_title: String = "Sieg!"
## Siegtext; `%s` ist der Name des Boss (`BossEncounterConfig.display_name`).
@export var victory_format: String = "%s ist besiegt."
## Überschrift nach einer Niederlage.
@export var defeat_title: String = "Niederlage"
## Text nach einer Niederlage.
@export var defeat_text: String = "Versuch es erneut."
## Knopf: ein neuer Kampf.
@export var retry_button: String = "Wiederholen"
## Knopf: zurück zur Hauptszene.
@export var back_button: String = "Zurück"

@export_group("Pausenmenü")
## Knopf, der das Regeln-Fenster des Boss öffnet (nur bei einem Boss mit Regeln-Fenster).
@export var rules_button_text: String = "Boss-Regeln"

@export_group("Ansagen")
## So lange steht eine Ansage des Boss oben in der Mitte, in Millisekunden.
@export var announcement_duration_ms: float = 1800.0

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
## Überschrift über dem Material des Siegs (PRD_Beute_Fortschrittskette 4.5), unter der Auswahl.
@export var material_heading: String = "Material:"
## Eine Zeile des Materials; Platzhalter `{quantity}` und `{name}` (wie die Beute im Dungeon).
@export var material_entry_format: String = "{quantity}× {name}"
## Kantenlänge des Symbols einer Materialzeile in Pixeln der Basisauflösung (wie im Dungeon).
@export var material_icon_size_px: int = 48


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und jede Vorlage hat
## die Platzhalter, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"victory_title": victory_title,
		"defeat_title": defeat_title,
		"defeat_text": defeat_text,
		"retry_button": retry_button,
		"back_button": back_button,
		"rules_button_text": rules_button_text,
		"loot_prompt": loot_prompt,
		"choose_button": choose_button,
		"claim_failed_note": claim_failed_note,
		"material_heading": material_heading,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	if loot_icon_size_px <= 0:
		problems.append("loot_icon_size_px muss größer als 0 sein (ist %d)." % loot_icon_size_px)
	if material_icon_size_px <= 0:
		problems.append(
			"material_icon_size_px muss größer als 0 sein (ist %d)." % material_icon_size_px
		)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"material_entry_format", material_entry_format, PackedStringArray(["quantity", "name"])
		)
	)
	if not is_finite(announcement_duration_ms) or announcement_duration_ms <= 0.0:
		problems.append(
			"announcement_duration_ms muss größer als 0 sein (ist %s)." % announcement_duration_ms
		)
	if victory_format.count("%s") != 1:
		problems.append('victory_format braucht genau einen Platzhalter "%s" (der Boss).')
	if claimed_format.count("%s") != 1:
		problems.append('claimed_format braucht genau einen Platzhalter "%s" (das Item).')
	return problems
