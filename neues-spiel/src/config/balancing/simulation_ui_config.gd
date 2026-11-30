class_name SimulationUiConfig
extends Resource
## Texte, Formate und Farbstufen des Fensters „Balancing-Simulation“ (PRD Balancing-Simulation 3).
## Nur im Debug-Build zu sehen (Regel 10). Die Farben selbst kommen aus der Bewertung im Dungeon
## (`DungeonUiConfig.get_rating_color`), damit die Tabelle dieselbe Sprache spricht wie die Leiter.

@export_group("Fenster")
## Titel des Fensters und Text des Knopfs im Debug-Panel.
@export var window_title: String = "Balancing-Simulation"
## Kopf der ersten Spalte.
@export var column_figure: String = "Figur"
## Knopf: alle Zellen der Tabelle rechnen.
@export var run_all_button: String = "Alles berechnen"
## Knopf: die gewählte Zelle rechnen (auch per Doppelklick auf die Zelle).
@export var run_cell_button: String = "Zelle berechnen"
## Knopf: die laufende Rechnung abbrechen.
@export var cancel_button: String = "Abbrechen"

@export_group("Zellen")
## Eine Zelle ohne Ergebnis.
@export var empty_cell: String = "–"
## Eine Zelle, die gerade gerechnet wird.
@export var running_cell: String = "…"
## Zelle eines Bosses: Siegquote, Median der Kampfdauer, Median des Restlebens bei Sieg (Prozent).
## Beispiel: "95 % · 2:15 · 40 %".
@export var boss_cell_format: String = "{rate} % · {time} · {hp} %"
## Zelle eines Dungeons mit Niederlagen: Quote der geschafften Läufe und der Median der Zeit, die
## die Figur bei einer Niederlage erreicht hat. Beispiel: "40 % · Tod 2:10".
@export var dungeon_cell_format: String = "{rate} % · Tod {defeat}"
## Zelle eines Dungeons ohne Niederlage. Beispiel: "100 %".
@export var dungeon_cleared_cell_format: String = "{rate} %"
## Tooltip einer gerechneten Zelle. Platzhalter: `{content}`, `{figure}`, `{rate}`, `{runs}`,
## `{median}`, `{p10}`, `{p90}`, `{hp}`, `{defeat}`, `{timeouts}`, `{misses}`, `{hits}`.
@export_multiline var cell_tooltip_format: String = (
	"{content}, {figure}\n"
	+ "Erfolgsquote: {rate} % aus {runs} Läufen\n"
	+ "Dauer: Median {median}, 10 bis 90 %: {p10} bis {p90}\n"
	+ "Restleben bei Sieg (Median): {hp} %\n"
	+ "Niederlage nach (Median): {defeat}\n"
	+ "Zeitlimit erreicht: {timeouts} %\n"
	+ "Fehlschüsse je Kampf: {misses}\n"
	+ "Treffer / ausgewichen je Kampf:\n{hits}"
)
## Eine Zeile je Mechanik im Tooltip. Platzhalter: `{mechanic}`, `{hits}`, `{dodges}`.
@export var mechanic_line_format: String = "  {mechanic}: {hits} / {dodges}"
## Die Namen der Mechaniken in der Reihenfolge von `CombatMechanic.Kind`.
@export var mechanic_names: Array[String] = [
	"Berührung",
	"Arkankugel",
	"Feuerwand",
	"Strahlenkreuz",
	"Knochenspeer",
	"Grabfeld",
	"Knochengefängnis",
	"Seelenflut",
	"Seelenblitz",
	"Schlag",
	"Pfeil",
	"Strahl",
	"Todesexplosion",
	"Sturmangriff",
	"Todesgriff",
	"Frostnova",
	"Frostblitz",
	"Runengeschoss",
	"Runen-Welle",
	"Spiegelschild",
	"Siegel-Rückschlag",
	"Zeichen",
	"Sturz",
	"Korridor-Geschosse",
	"Leere",
	"Suchstrahl",
	"Schleimklumpen",
	"Giftpfütze",
]

@export_group("Farbstufen")
## Ab dieser Erfolgsquote (0 bis 1) ist eine Zelle „leicht“ (Farbe der Bewertung). Beispiel: 0,9.
@export var easy_min_rate: float = 0.9
## Ab dieser Erfolgsquote ist sie „angemessen“. Beispiel: 0,6.
@export var fair_min_rate: float = 0.6
## Ab dieser Erfolgsquote ist sie „schwer“, darunter „sehr schwer“. Beispiel: 0,3.
@export var hard_min_rate: float = 0.3

@export_group("Stand")
## Stand ohne Rechnung. Platzhalter: `{boss_runs}`, `{dungeon_runs}` (Läufe je Zelle).
@export var idle_format: String = (
	"Bosse: {boss_runs} Läufe je Zelle, Dungeons: {dungeon_runs}. Zelle wählen und „Zelle"
	+ " berechnen“ (oder doppelklicken), oder alles berechnen."
)
## Stand während der Rechnung. Platzhalter: `{done}`, `{total}`.
@export var progress_format: String = "{done} von {total} Läufen gerechnet …"
## Stand nach der Rechnung. Platzhalter: `{total}`, `{seconds}`.
@export var done_format: String = "Fertig: {total} Läufe in {seconds} s."
## Stand nach einem Abbruch.
@export var cancelled_text: String = "Abgebrochen. Fertige Zellen bleiben stehen."
## Die Annahmen unter der Tabelle. Platzhalter: `{step}` (ms), `{limit}` (Kampfzeit).
@export_multiline var assumptions_format: String = (
	"Annahmen: Die Figur weicht jedem Treffer mit der Chance seiner Mechanik aus (siehe"
	+ " simulation_assumptions.tres) und nutzt Blink nur gegen Feuerwand und Knochengefängnis. Im"
	+ " Boss-Kampf steht sie und geht nur um einen immunen Boss herum, der ihr Ziel verdeckt; im"
	+ " Dungeon läuft sie vor den Gegnern weg, sammelt jeden EXP-Orb und wählt zufällige Karten."
	+ " Zeitschritt {step} ms, Zeitlimit {limit}. Keine Kunstwerke."
)


## Die Bewertung zu dieser Erfolgsquote (0 bis 1): ihre Farbe zeigt die Zelle.
func get_rating(success_rate: float) -> RecommendedPower.Rating:
	if success_rate >= easy_min_rate:
		return RecommendedPower.Rating.EASY
	if success_rate >= fair_min_rate:
		return RecommendedPower.Rating.FAIR
	if success_rate >= hard_min_rate:
		return RecommendedPower.Rating.HARD
	return RecommendedPower.Rating.VERY_HARD


## Der Name dieser Mechanik.
func get_mechanic_name(kind: CombatMechanic.Kind) -> String:
	return mechanic_names[kind]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"window_title": PackedStringArray(),
		"column_figure": PackedStringArray(),
		"run_all_button": PackedStringArray(),
		"run_cell_button": PackedStringArray(),
		"cancel_button": PackedStringArray(),
		"empty_cell": PackedStringArray(),
		"running_cell": PackedStringArray(),
		"boss_cell_format": PackedStringArray(["rate", "time", "hp"]),
		"dungeon_cell_format": PackedStringArray(["rate", "defeat"]),
		"dungeon_cleared_cell_format": PackedStringArray(["rate"]),
		"cell_tooltip_format":
		PackedStringArray(
			[
				"content",
				"figure",
				"rate",
				"runs",
				"median",
				"p10",
				"p90",
				"hp",
				"defeat",
				"timeouts",
				"misses",
				"hits"
			]
		),
		"mechanic_line_format": PackedStringArray(["mechanic", "hits", "dodges"]),
		"idle_format": PackedStringArray(["boss_runs", "dungeon_runs"]),
		"progress_format": PackedStringArray(["done", "total"]),
		"done_format": PackedStringArray(["total", "seconds"]),
		"cancelled_text": PackedStringArray(),
		"assumptions_format": PackedStringArray(["step", "limit"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	if mechanic_names.size() != CombatMechanic.Kind.size():
		problems.append(
			(
				"mechanic_names braucht %d Namen (ist %d)."
				% [CombatMechanic.Kind.size(), mechanic_names.size()]
			)
		)
	if not (0.0 <= hard_min_rate and hard_min_rate <= fair_min_rate):
		problems.append("Farbstufen: 0 <= hard_min_rate <= fair_min_rate.")
	if not (fair_min_rate <= easy_min_rate and easy_min_rate <= 1.0):
		problems.append("Farbstufen: fair_min_rate <= easy_min_rate <= 1.")
	return problems
