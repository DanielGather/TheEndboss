class_name BalancingUiConfig
extends Resource
## Texte, Spalten und Zahlenformat der Balancing-Vorschau (PRD_Dungeon_Skalierung 14.5): eine
## Tabelle über viele Stufen eines Dungeons, damit Kurven geprüft werden können, ohne jede Stufe zu
## spielen. Nur im Debug-Build sichtbar (Regel 10). Die Vorlagen haben benannte Platzhalter in
## geschweiften Klammern; `validate()` prüft, dass jeder da ist.

@export_group("Fenster")
## Titel des Fensters und des Knopfes, der es öffnet.
@export var window_title: String = "Balancing-Vorschau"
## Beschriftung der Dungeon-Auswahl.
@export var dungeon_label: String = "Dungeon"
## Beschriftung der Gegner-Auswahl.
@export var enemy_label: String = "Gegner"
## Beschriftung der ersten Stufe.
@export var from_tier_label: String = "Von Stufe"
## Beschriftung der letzten Stufe.
@export var to_tier_label: String = "Bis Stufe"
## Beschriftung der Minute, zu der die Gegnerwerte gelten.
@export var minute_label: String = "Minute"
## Knopf: Tabelle als CSV speichern.
@export var export_button: String = "Als CSV exportieren"
## Meldung nach dem Speichern; Platzhalter `{path}` (der Pfad der Datei).
@export var export_done_format: String = "Gespeichert: {path}"
## Dateiname der CSV im Benutzerordner.
@export var csv_file_name: String = "balancing_preview.csv"

@export_group("Vorgaben")
## Erste Stufe beim Öffnen (mindestens 1). Beispiel: 1.
@export var default_from_tier: int = 1
## Letzte Stufe beim Öffnen (mindestens die erste). Beispiel: 50.
@export var default_to_tier: int = 50
## Minute beim Öffnen (mindestens 0). Beispiel: 0.
@export var default_minute: float = 0.0
## Obergrenze der wählbaren Stufe in den Feldern (mindestens 1). Beispiel: 500.
@export var max_selectable_tier: int = 500
## Obergrenze der wählbaren Minute (größer als 0). Beispiel: 60.
@export var max_selectable_minute: float = 60.0

@export_group("Spalten")
## Minuten, zu denen "Credits/s" gezeigt wird (mindestens eine). Beispiel: [0, 2, 5].
@export var credit_minutes: Array[float] = []
## Minuten, zu denen "Elite-Chance" gezeigt wird (mindestens eine). Beispiel: [0, 5].
@export var elite_chance_minutes: Array[float] = []
## Spalte: Stufe.
@export var column_tier: String = "Stufe"
## Spalte: Leben des Gegners.
@export var column_hp: String = "Leben"
## Spalte: Schaden pro Treffer.
@export var column_damage: String = "Schaden"
## Spalte: Tempo.
@export var column_speed: String = "Tempo"
## Spalte: Leben als Elite.
@export var column_elite_hp: String = "Elite-Leben"
## Spalte: Credits pro Sekunde; Platzhalter `{minute}`.
@export var column_credits_format: String = "Credits/s (Min. {minute})"
## Spalte: Elite-Chance in Prozent; Platzhalter `{minute}`.
@export var column_elite_chance_format: String = "Elite-Chance % (Min. {minute})"
## Spalte: empfohlene Stärke.
@export var column_recommended: String = "Empf. Stärke"
## Spalte: Treffer bis zum Kill des Gegners.
@export var column_hits_to_kill: String = "Treffer bis Kill"
## Spalte: Treffer des Gegners bis zum Tod der Figur.
@export var column_hits_to_death: String = "Treffer bis Tod"
## Spalte: Bewertung des aktuellen Charakters.
@export var column_rating: String = "Bewertung"

@export_group("Zahlen")
## Nachkommastellen der Zahlen (mindestens 0). Beispiel: 2.
@export var decimals: int = 2
## Trennzeichen der Spalten in der CSV (ein Zeichen). Beispiel: ";" (deutsches Excel).
@export var csv_separator: String = ";"
## Dezimaltrennzeichen in Tabelle und CSV (ein Zeichen). Beispiel: ",".
@export var decimal_separator: String = ","

@export_group("Balancing-Leiter")
## Titel des Fensters und Knopfs der Balancing-Leiter (PRD Balancing-Leiter 10).
@export var ladder_window_title: String = "Balancing-Leiter"
## Spalte mit dem Namen der Referenzfigur.
@export var ladder_column_figure: String = "Figur"
## Spalte mit der Stärke im Boss-Kampf.
@export var ladder_column_power: String = "Stärke"
## Spalte mit dem Zuwachs über die Grundwerte; Platzhalter `{factor}` (z. B. "x3,2").
@export var ladder_column_growth: String = "Zuwachs"
## Spalten der Aufteilung; Platzhalter `{source}` (Name der Quelle).
@export var ladder_column_share_format: String = "{source} %"
## Namen der Quellen in der Reihenfolge Ausrüstung, Passivbaum, Talente, Grundwerte.
@export var ladder_source_names: Array[String] = [
	"Ausrüstung", "Passivbaum", "Talente", "Grundwerte", "Stab und Runen"
]
## Eine Zelle; Platzhalter `{rating}` (Wort) und `{ratio}` (Stärke durch Ziel).
@export var ladder_cell_format: String = "{rating} ({ratio})"
## Tooltip einer Zelle; Platzhalter `{target}` (Zielstärke).
@export var ladder_cell_tooltip_format: String = "Zielstärke: {target}"
## Zeile unter der Tabelle, wenn jede Quelle im Budget liegt.
@export var ladder_budget_ok_text: String = "Budget: alle Quellen im Rahmen."
## Zeile unter der Tabelle mit den Verstößen; Platzhalter `{problems}`.
@export var ladder_budget_problem_format: String = "Budget überschritten: {problems}"

@export_group("Herkunft")
## Namen der fünf Ebenen für den Tooltip, in der Reihenfolge der Hierarchie: global, Gegnertyp,
## Dungeon, Dungeon-Gegner, Stufe.
@export var origin_names: Array[String] = []
## Tooltip eines Werts; Platzhalter `{tier_factor}`, `{tier_origin}`, `{time_factor}`,
## `{time_origin}` (die Ebene, die die Kurve zuletzt gesetzt hat).
@export_multiline var tooltip_format: String = (
	"Stufe: x{tier_factor} ({tier_origin})\n" + "Zeit: x{time_factor} ({time_origin})"
)


## Eine Zahl mit `decimals` Nachkommastellen und dem Dezimaltrennzeichen.
func format_number(number: float) -> String:
	var fixed_decimals := ("%." + str(decimals) + "f") % number
	return fixed_decimals.replace(".", decimal_separator)


## Der Name der Ebene für den Tooltip.
func get_origin_name(origin: ResolvedValues.Origin) -> String:
	return origin_names[origin]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"window_title": PackedStringArray(),
		"dungeon_label": PackedStringArray(),
		"enemy_label": PackedStringArray(),
		"from_tier_label": PackedStringArray(),
		"to_tier_label": PackedStringArray(),
		"minute_label": PackedStringArray(),
		"export_button": PackedStringArray(),
		"export_done_format": PackedStringArray(["path"]),
		"csv_file_name": PackedStringArray(),
		"column_tier": PackedStringArray(),
		"column_hp": PackedStringArray(),
		"column_damage": PackedStringArray(),
		"column_speed": PackedStringArray(),
		"column_elite_hp": PackedStringArray(),
		"column_credits_format": PackedStringArray(["minute"]),
		"column_elite_chance_format": PackedStringArray(["minute"]),
		"column_recommended": PackedStringArray(),
		"column_hits_to_kill": PackedStringArray(),
		"column_hits_to_death": PackedStringArray(),
		"column_rating": PackedStringArray(),
		"tooltip_format":
		PackedStringArray(["tier_factor", "tier_origin", "time_factor", "time_origin"]),
		"ladder_window_title": PackedStringArray(),
		"ladder_column_figure": PackedStringArray(),
		"ladder_column_power": PackedStringArray(),
		"ladder_column_growth": PackedStringArray(),
		"ladder_column_share_format": PackedStringArray(["source"]),
		"ladder_cell_format": PackedStringArray(["rating", "ratio"]),
		"ladder_cell_tooltip_format": PackedStringArray(["target"]),
		"ladder_budget_ok_text": PackedStringArray(),
		"ladder_budget_problem_format": PackedStringArray(["problems"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	if default_from_tier < 1 or default_to_tier < default_from_tier:
		problems.append("default_from_tier/default_to_tier müssen 1 <= von <= bis sein.")
	if max_selectable_tier < default_to_tier:
		problems.append("max_selectable_tier darf nicht unter default_to_tier liegen.")
	problems.append_array(ConfigChecks.find_non_negative_problems("default_minute", default_minute))
	problems.append_array(
		ConfigChecks.find_positive_problems("max_selectable_minute", max_selectable_minute)
	)
	if credit_minutes.is_empty():
		problems.append("credit_minutes ist leer.")
	if elite_chance_minutes.is_empty():
		problems.append("elite_chance_minutes ist leer.")
	if decimals < 0:
		problems.append("decimals muss mindestens 0 sein (ist %d)." % decimals)
	if csv_separator.length() != 1 or decimal_separator.length() != 1:
		problems.append("csv_separator und decimal_separator sind je ein Zeichen.")
	if csv_separator == decimal_separator:
		problems.append("csv_separator und decimal_separator müssen verschieden sein.")
	if ladder_source_names.size() != PowerBreakdown.Source.size():
		problems.append(
			(
				"ladder_source_names braucht %d Namen (ist %d)."
				% [PowerBreakdown.Source.size(), ladder_source_names.size()]
			)
		)
	if origin_names.size() != ResolvedValues.Origin.size():
		problems.append(
			(
				"origin_names braucht %d Namen (ist %d)."
				% [ResolvedValues.Origin.size(), origin_names.size()]
			)
		)
	return problems
