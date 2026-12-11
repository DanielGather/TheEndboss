class_name BuildInfoConfig
extends Resource
## Die Texte der Seiten „Zauber und Karten“ und „Wegmarken“ im Regeln-Fenster und in der
## Enzyklopädie (PRD Karten, Builds und Entwicklungen, Etappe A8, Regel 12; `SpellBuildInfoBuilder`,
## `WaypointInfoBuilder`). Hängt an der `DungeonInfoUiConfig` (`build_info`). Alle Zahlen kommen aus
## den Configs des Spiels (`UpgradePoolConfig`, `UpgradeLimits`, `WaypointConfig`) und werden in die
## Vorlagen eingesetzt; Namen und Beschreibungen der Karten und Optionen aus ihren Configs.

@export_group("Karten im Level-up")
## Überschrift der Regeln zur Auswahl.
@export var choice_heading: String = "Die Auswahl beim Level-up"
## Die Regeln der Auswahl, eine Zeile je Gedanke. Platzhalter `{resonance}` (Prozent je gewählter
## Karte mit demselben Merkmal) und `{resonance_max}` (höchster Faktor).
@export var choice_lines: Array[String] = [
	(
		"Die Auswahl hat Plätze: Eine Karte gehört zu deinem Start-Zauber (seine Zauberkarte oder"
		+ " eine Karte zu seiner Art, zum Beispiel Geschosse), eine zu seinem Element, die übrigen"
		+ " sind frei."
	),
	(
		"Karten zu dem, was du schon gewählt hast, kommen öfter: Jede gewählte Karte mit demselben"
		+ " Merkmal hebt die Chance um {resonance} %, höchstens auf das {resonance_max}-Fache."
	),
	(
		"Karten mit Element kommen nur, wenn dein Build das Element hat. Ihr Name folgt dem Element"
		+ " deines Start-Zaubers (Glühende Macht, Geladene Macht, Eisige Macht)."
	),
	(
		"Wandelkarten (episch, höchstens eine je Lauf) geben deinem Start-Zauber ein zweites"
		+ " Element. Es zählt für deine Karten und Reaktionen; Name und Element des Zaubers bleiben."
	),
	(
		"Reaktionen (legendär) kommen nur mit zwei Elementen im Build: Plasma (Feuer und Blitz),"
		+ " Thermoschock (Feuer und Frost) und Supraleiter (Frost und Blitz, nur mit einer Kette)."
	),
]

@export_group("Erhöht und mehr")
## Überschrift zu den beiden Arten von Schadensprozenten.
@export var damage_heading: String = "Erhöhter und mehr Schaden"
## Die Regeln, eine Zeile je Gedanke. Platzhalter `{cap}` (höchster Faktor aller „mehr“ zusammen).
@export var damage_lines: Array[String] = [
	(
		"„+10 % erhöhter Schaden“ zählt mit allen anderen Prozenten zusammen (Ausrüstung,"
		+ " Passivbaum, Runen, Talente, Karten) und rechnet dann vom Grundwert deines Stabs."
	),
	(
		"„30 % mehr Schaden“ wird mit allem anderen malgenommen: 30 % und 40 % mehr ergeben"
		+ " das 1,82-Fache."
	),
	"Alles „mehr“ zusammen höchstens das {cap}-Fache.",
	(
		"Der Schlüsselstein Kritischer Fokus steht außerhalb dieser Grenze: Er wird zusätzlich"
		+ " malgenommen."
	),
]

@export_group("Zauberrang")
## Überschrift zu Zauberrang, Entwicklung und Vollendung.
@export var rank_heading: String = "Zauberrang und Entwicklungen"
## Die Regeln, eine Zeile je Gedanke. Platzhalter `{evolution_rank}` und `{completion_rank}`.
@export var rank_lines: Array[String] = [
	(
		"Jeder Start-Zauber hat eigene Zauberkarten (je höchstens 3-mal). Jede Wahl hebt seinen"
		+ " Zauberrang um 1; die Fähigkeitsleiste zeigt den Rang als Punkte unter dem Zauber."
	),
	(
		"Bei Zauberrang {evolution_rank} bietet das nächste Level-up die drei Entwicklungen deines"
		+ " Start-Zaubers an. Eine Entwicklung behält die Gestalt deiner Talente; sie ändert nur,"
		+ " wer, wann oder wo geworfen wird."
	),
	(
		"Bei Zauberrang {completion_rank} kommt die Vollendung der gewählten Entwicklung, und, sobald"
		+ " die passende Zusatz-Fähigkeit Stufe 5 hat, die Verschmelzung. Du wählst eins von beiden."
	),
	(
		"Du kannst ablehnen; dann kommt das Angebot in diesem Lauf nicht wieder. Neu würfeln und"
		+ " verbannen gehen dabei nicht."
	),
]
## Überschrift der Entwicklungen eines Start-Zaubers; Platzhalter `{spell}`.
@export var evolution_group_format: String = "Entwicklungen: {spell}"
## Kennzeichnung einer Vollendung vor ihrem Namen; Platzhalter `{name}` und `{evolution}`.
@export var completion_format: String = "{name} (Vollendung von {evolution})"
## Kennzeichnung einer Verschmelzung vor ihrem Namen; Platzhalter `{name}` und `{requires}`.
@export var spell_fusion_format: String = "{name} (Verschmelzung mit {requires})"

@export_group("Formen")
## Überschrift der Formen in einem Element; Platzhalter `{element}`.
@export var forms_heading_format: String = "Formen im Element {element}"
## Erklärung der Formen oben im Abschnitt.
@export var forms_intro: String = (
	"Startest du mit einem Zauber dieses Elements, werden Welle, Mantel und Schauer und ihre"
	+ " Wandlungen und Verschmelzungen zu diesen Formen: gleiche Werte, anderes Element,"
	+ " anderer Zustand, andere Optik."
)
## Eine Form; Platzhalter `{fire}` (Name im Feuer) und `{name}` (Name im Element).
@export var form_line_format: String = "{fire} → {name}"

@export_group("Wegmarken")
## Überschrift der Regeln der Wegmarken.
@export var waypoint_rules_heading: String = "Wegmarken"
## Die Regeln, eine Zeile je Gedanke. Platzhalter `{levels}` (alle Level mit Wegmarke).
@export var waypoint_rules_lines: Array[String] = [
	(
		"Auf Level {levels} wird das Spiel kurz langsamer, dann öffnet sich die Wegmarke mit drei"
		+ " Karten. Du musst eine wählen; ablehnen, neu würfeln und verbannen gehen nicht."
	),
	(
		"Pfade gelten nur für Fähigkeiten ihrer Art. Karten dieser Art kommen häufiger, Karten ohne"
		+ " sie und ohne dein Element seltener."
	),
	(
		"Jeder Pakt höchstens einmal je Lauf. Opfer, Verschmelzung und Zauberbund fragen in einem"
		+ " zweiten Schritt."
	),
	(
		"Viele Optionen musst du erst freischalten. Passt keine Option, kommt {filler}. Das"
		+ " Ergebnisfenster nach einem Lauf nennt, was du freigeschaltet hast."
	),
]
## Überschrift einer Art von Wegmarken-Optionen; Platzhalter `{kind}` und `{levels}`.
@export var waypoint_kind_heading_format: String = "{kind} (Level {levels})"
## Die Namen der Arten in der Reihenfolge von `WaypointOption.Kind` (Pfad, Schlüsselstein, Pakt,
## Lückenfüller).
@export
var waypoint_kind_names: Array[String] = ["Pfade", "Schlüsselsteine", "Pakte", "Lückenfüller"]
## Zeile der Freischaltung; Platzhalter `{condition}`.
@export var waypoint_unlock_format: String = "Freischaltung: {condition}"
## Zeile einer Option ohne Freischaltung.
@export var waypoint_free_text: String = "Von Anfang an frei."
## Trennt Level in einer Aufzählung.
@export var level_separator: String = ", "
## Steht vor dem letzten von mehreren Leveln.
@export var level_last_separator: String = " und "


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for field: String in [
		"choice_heading",
		"damage_heading",
		"rank_heading",
		"evolution_group_format",
		"completion_format",
		"spell_fusion_format",
		"forms_heading_format",
		"forms_intro",
		"form_line_format",
		"waypoint_rules_heading",
		"waypoint_kind_heading_format",
		"waypoint_unlock_format",
		"waypoint_free_text",
	]:
		if str(get(field)).strip_edges().is_empty():
			problems.append("%s fehlt." % field)
	for list_field: String in [
		"choice_lines", "damage_lines", "rank_lines", "waypoint_rules_lines"
	]:
		var lines: Array[String] = get(list_field)
		if lines.is_empty() or lines.any(func(line: String) -> bool: return line.is_empty()):
			problems.append("%s braucht Zeilen ohne leere." % list_field)
	if waypoint_kind_names.size() != WaypointOption.Kind.size():
		problems.append("waypoint_kind_names braucht einen Namen je Art.")
	_require(problems, "evolution_group_format", evolution_group_format, "{spell}")
	_require(problems, "waypoint_unlock_format", waypoint_unlock_format, "{condition}")
	_require(problems, "form_line_format", form_line_format, "{name}")
	return problems


func _require(problems: Array[String], field: String, text: String, placeholder: String) -> void:
	if not text.contains(placeholder):
		problems.append("%s braucht den Platzhalter %s." % [field, placeholder])
