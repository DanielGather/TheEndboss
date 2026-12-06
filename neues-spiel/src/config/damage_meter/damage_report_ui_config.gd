class_name DamageReportUiConfig
extends Resource
## Texte, Spalten und Symbole des Auswertungsfensters des Damage-Meters (PRD Damage-Meter A6,
## Regel 8): Kopf (Gesamtschaden, Gesamt-DPS, Laufzeit, Kills, Overkill), die Tabelle der Quellen
## mit ihren Spalten (Überschrift, Erklärung als Tooltip, Breite), die Abschnitte „Gewählte Karten“
## und „Heilung / Absorb“. Zahlenformate, Namen und Farben der Quellen stehen in der
## `DamageMeterConfig`; Namen und Farben der Seltenheiten in `DungeonUiConfig` und
## `UpgradePoolConfig`.

## Die Spalten der Tabelle in der Reihenfolge der Anzeige (PRD A6).
const COLUMN_NAME: StringName = &"name"
const COLUMN_DAMAGE: StringName = &"damage"
const COLUMN_SHARE: StringName = &"share"
const COLUMN_DPS: StringName = &"dps"
const COLUMN_DPS_RUN: StringName = &"dps_run"
const COLUMN_ACTIVE: StringName = &"active"
const COLUMN_HITS: StringName = &"hits"
const COLUMN_CRIT_RATE: StringName = &"crit_rate"
const COLUMN_HIGHEST: StringName = &"highest"
const COLUMN_HIGHEST_CRIT: StringName = &"highest_crit"
const COLUMN_AVERAGE: StringName = &"average"
const COLUMN_KILLS: StringName = &"kills"
const COLUMN_OVERKILL: StringName = &"overkill"
const ALL_COLUMNS: Array[StringName] = [
	COLUMN_NAME,
	COLUMN_DAMAGE,
	COLUMN_SHARE,
	COLUMN_DPS,
	COLUMN_DPS_RUN,
	COLUMN_ACTIVE,
	COLUMN_HITS,
	COLUMN_CRIT_RATE,
	COLUMN_HIGHEST,
	COLUMN_HIGHEST_CRIT,
	COLUMN_AVERAGE,
	COLUMN_KILLS,
	COLUMN_OVERKILL,
]

@export_group("Fenster")
## Titel im Kopf des Fensters.
@export var title: String = "Schadensauswertung"
## Reiter mit der Tabelle der Quellen.
@export var damage_tab_text: String = "Schaden"
## Reiter mit den gewählten Karten.
@export var cards_tab_text: String = "Karten"
## Reiter mit Heilung und Absorb.
@export var heal_tab_text: String = "Heilung"
## Knopf unten, der das Fenster schließt (wie Esc und ✕).
@export var close_text: String = "Schließen"

@export_group("Kopf")
## Überschrift des Gesamtschadens.
@export var head_total_text: String = "Gesamtschaden"
## Erklärung des Gesamtschadens (Tooltip).
@export_multiline var head_total_tooltip: String = (
	"Effektiver Schaden: nur, was wirklich Leben abzieht, dazu was Gegner-Schilde schlucken."
	+ " Schaden über das Restleben hinaus steht getrennt als Overkill."
)
## Überschrift der Gesamt-DPS.
@export var head_dps_text: String = "Gesamt-DPS"
## Erklärung der Gesamt-DPS (Tooltip).
@export_multiline
var head_dps_tooltip: String = "Effektiver Schaden aller Quellen je Sekunde Laufzeit."
## Überschrift der Laufzeit.
@export var head_time_text: String = "Laufzeit"
## Erklärung der Laufzeit (Tooltip).
@export_multiline var head_time_tooltip: String = "Kampfzeit ohne Pausen."
## Überschrift der Kills.
@export var head_kills_text: String = "Kills"
## Überschrift des Overkills.
@export var head_overkill_text: String = "Overkill"
## Erklärung des Overkills (Tooltip).
@export_multiline
var head_overkill_tooltip: String = "Über das Restleben hinaus; zählt nicht als effektiver Schaden."
## Mindestbreite jeder Kennzahl im Kopf (px, vor dem UI-Maßstab), damit sie nicht aneinanderstoßen.
@export var head_block_min_width_px: float = 170.0

@export_group("Tabelle")
## Überschrift je Spalte (`ALL_COLUMNS`).
@export var column_texts: Dictionary[StringName, String] = {
	&"name": "Quelle",
	&"damage": "Schaden",
	&"share": "Anteil",
	&"dps": "DPS",
	&"dps_run": "DPS Lauf",
	&"active": "Aktiv",
	&"hits": "Treffer",
	&"crit_rate": "Krit",
	&"highest": "Max.",
	&"highest_crit": "Max. Krit",
	&"average": "Ø",
	&"kills": "Kills",
	&"overkill": "Overkill",
}
## Erklärung je Spalte als Tooltip der Überschrift (`ALL_COLUMNS`).
@export var column_tooltips: Dictionary[StringName, String] = {
	&"name": "Zauber, Karte oder andere Quelle. Klick auf eine Zeile zeigt ihre Teile.",
	&"damage": "Effektiver Schaden: was Leben abzieht oder ein Gegner-Schild schluckt.",
	&"share": "Anteil am effektiven Schaden aller Quellen.",
	&"dps":
	(
		"DPS seit Erhalt: Schaden je Sekunde, seit die Quelle da ist (eine spät gewählte Karte"
		+ " zählt ab ihrer Wahl; die ersten Sekunden rechnen mit einer Mindestzeit)."
	),
	&"dps_run": "Schaden je Sekunde über den ganzen Lauf, auch die Zeit vor dem Erhalt.",
	&"active": "Wie lange die Quelle im Lauf da war (bis zum Ende oder zur Verschmelzung).",
	&"hits": "Treffer und Takte (Brand, Boden).",
	&"crit_rate": "Anteil der kritischen Treffer. Takte sind nie kritisch.",
	&"highest": "Höchster Treffer: der höchste effektive Schaden eines Treffers oder Takts.",
	&"highest_crit": "Höchster Krit: der höchste effektive Schaden eines kritischen Treffers.",
	&"average": "Durchschnitt: effektiver Schaden je Treffer oder Takt.",
	&"kills": "Tödliche Treffer und Takte.",
	&"overkill": "Schaden über das Restleben hinaus; zählt nicht zum effektiven Schaden.",
}
## Breite je Spalte (px, vor dem UI-Maßstab); beim Namen die ganze Namensspalte.
@export var column_widths_px: Dictionary[StringName, float] = {
	&"name": 240.0,
	&"damage": 110.0,
	&"share": 84.0,
	&"dps": 100.0,
	&"dps_run": 118.0,
	&"active": 80.0,
	&"hits": 92.0,
	&"crit_rate": 72.0,
	&"highest": 100.0,
	&"highest_crit": 116.0,
	&"average": 100.0,
	&"kills": 72.0,
	&"overkill": 102.0,
}
## Nach dieser Spalte ist die Tabelle beim Öffnen sortiert (absteigend).
@export var default_sort_column: StringName = &"dps"
## Zeichen hinter der Überschrift der Spalte, nach der absteigend sortiert ist.
@export var sort_descending_mark: String = "↓"
## Zeichen hinter der Überschrift der Spalte, nach der aufsteigend sortiert ist.
@export var sort_ascending_mark: String = "↑"
## Einzug der Teile unter ihrer Quelle (px, vor dem UI-Maßstab).
@export var part_indent_px: float = 32.0
## Breite des Markers in der Farbe der Quelle vor ihrem Namen (px, vor dem UI-Maßstab).
@export var marker_width_px: float = 4.0
## Symbol einer aufgeklappten Quelle (Lucide „chevron-down“).
@export var expanded_icon: Texture2D
## Symbol einer zugeklappten Quelle (Lucide „chevron-right“).
@export var collapsed_icon: Texture2D
## Tooltip einer Quelle, die sich aufklappen lässt.
@export var expand_tooltip: String = "Klicken zeigt, woraus der Schaden besteht."
## Stufe einer Karten-Fähigkeit unter ihrem Namen; Platzhalter `{level}`.
@export var stage_format: String = "Stufe {level}"
## Stufe und Wandlung einer Karten-Fähigkeit; Platzhalter `{level}` und `{transformation}`.
@export var stage_transformation_format: String = "Stufe {level} · {transformation}"
## Zelle ohne Wert (Krit-Quote ohne Treffer, höchster Krit ohne Krit).
@export var missing_value_text: String = "–"
## Hinweis, solange der Lauf keinen Schaden hat.
@export var empty_text: String = "Noch kein Schaden in diesem Lauf."

@export_group("Karten")
## Überschrift der Spalte mit dem Zeitpunkt der Wahl.
@export var card_time_text: String = "Zeit"
## Überschrift der Spalte mit dem Namen der Karte.
@export var card_name_text: String = "Karte"
## Überschrift der Spalte mit der Seltenheit.
@export var card_rarity_text: String = "Seltenheit"
## Überschrift der Spalte mit der Stufe nach der Wahl.
@export var card_level_text: String = "Stufe"
## Erklärung über der Liste.
@export_multiline
var cards_hint_text: String = "Alle gewählten Karten mit Zeitpunkt, auch ohne eigenen Schaden."
## Hinweis, solange keine Karte gewählt ist (auch im Boss-Kampf).
@export var cards_empty_text: String = "Keine Karte gewählt."

@export_group("Heilung")
## Überschrift der Heilung.
@export var heal_heading_text: String = "Heilung"
## Überschrift der Spalte mit der Quelle (Heilung und Absorb).
@export var heal_source_text: String = "Quelle"
## Überschrift der Spalte mit dem geheilten Leben.
@export var heal_amount_text: String = "Geheilt"
## Überschrift der Spalte Heilung je Sekunde.
@export var heal_hps_text: String = "HPS"
## Erklärung der Heilung je Sekunde (Tooltip).
@export var heal_hps_tooltip: String = "Geheiltes Leben je Sekunde Laufzeit."
## Überschrift der Spalte mit dem Anteil an der ganzen Heilung.
@export var heal_share_text: String = "Anteil"
## Die Summenzeile (Heilung und Absorb).
@export var total_text: String = "Gesamt"
## Hinweis ohne Heilung.
@export var heal_empty_text: String = "In diesem Lauf wurde nichts geheilt."
## Überschrift des Absorbs.
@export var absorb_heading_text: String = "Absorb"
## Erklärung des Absorbs (Tooltip der Überschrift).
@export var absorb_tooltip: String = "Schaden, den deine eigene Barriere geschluckt hat."
## Überschrift der Spalte mit dem geschluckten Schaden.
@export var absorb_amount_text: String = "Geschluckt"
## Hinweis ohne Absorb.
@export var absorb_empty_text: String = "Deine Barriere hat nichts geschluckt."
## Breite der Zahlenspalten in Karten und Heilung (px, vor dem UI-Maßstab).
@export var section_value_column_px: float = 140.0

@export_group("Verlauf")
## Beschriftung des Reiters mit dem DPS-Verlauf.
@export var chart_tab_text: String = "Verlauf"
## Erklärung über dem Diagramm.
@export_multiline
var chart_hint_text: String = "DPS über die Laufzeit. Weitere Linien schaltest du unten zu."
## Hinweis, solange es keinen Schaden gibt.
@export var chart_empty_text: String = "Noch kein Schaden in diesem Lauf."
## Tooltip der Schalter unter dem Diagramm.
@export var chart_switch_tooltip: String = "Linie ein- oder ausblenden."
## Zeile einer Kartenwahl im Hover-Text; Platzhalter `{card}`, `{level}`.
@export var chart_hover_card_format: String = "Karte: {card} (Stufe {level})"
## Zeile einer Linie im Hover-Text; Platzhalter `{name}`, `{dps}`.
@export var chart_hover_value_format: String = "{name}: {dps} DPS"
## Hinweis im Hover-Text, dass die Werte geglättet sind (nur mit Glättung); Platzhalter `{seconds}`.
@export var chart_hover_smoothing_format: String = "Mittel über {seconds} s"
## Höhe des Diagramms (px, vor dem UI-Maßstab).
@export var chart_height_px: float = 440.0
## Breite links für die Werte der y-Achse (px, vor dem UI-Maßstab).
@export var chart_value_axis_px: float = 80.0
## Breite rechts für die Namen am Linienende (px, vor dem UI-Maßstab).
@export var chart_name_column_px: float = 190.0
## Abstand zwischen Achse und Beschriftung (px).
@export var chart_label_gap_px: float = 8.0
## Länge der Striche an den Zeitmarken unter der Achse (px).
@export var chart_tick_px: float = 4.0
## Halbmesser des Punkts oben an jeder Marke einer Kartenwahl (px).
@export var chart_marker_dot_px: float = 3.0
## Stärke des Farbstrichs vor dem Namen am Linienende (px).
@export var chart_stub_width_px: float = 3.0
## Länge des Farbstrichs vor dem Namen am Linienende (px).
@export var chart_name_stub_px: float = 14.0
## Lücke zwischen zwei Strichen einer gestrichelten Linie (px).
@export var chart_line_gap_px: float = 6.0
## So viele gleiche Schritte hat die y-Achse (0 bis Obergrenze).
@export var chart_value_ticks: int = 4
## Erlaubte Schritte der Zeit-Achse (Sekunden), der kleinste passende gilt.
@export var chart_time_steps_s: PackedFloat32Array = PackedFloat32Array(
	[5.0, 10.0, 15.0, 30.0, 60.0, 120.0, 300.0, 600.0, 900.0, 1800.0, 3600.0]
)
## Höchstens so viele Marken auf der Zeit-Achse (0 eingeschlossen).
@export var chart_max_time_ticks: int = 7
## So nah (px) muss der Zeiger einer Kartenwahl sein, damit der Hover-Text sie nennt.
@export var chart_marker_hover_px: float = 8.0
## Farbe der Achsen.
@export var chart_axis_color: Color = Color(1.0, 1.0, 1.0, 0.35)
## Farbe der waagrechten Hilfslinien.
@export var chart_grid_color: Color = Color(1.0, 1.0, 1.0, 0.07)
## Farbe der senkrechten Linie unter dem Zeiger.
@export var chart_hover_color: Color = Color(1.0, 1.0, 1.0, 0.45)
## Deckkraft der Marken für Kartenwahlen (Farbe der Seltenheit).
@export_range(0.0, 1.0) var chart_marker_alpha: float = 0.6
## Größe der Linienprobe vor jedem Schalter (px, vor dem UI-Maßstab).
@export var chart_swatch_size_px: Vector2 = Vector2(32.0, 16.0)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for column in ALL_COLUMNS:
		if column_texts.get(column, "").strip_edges().is_empty():
			problems.append("column_texts braucht eine Überschrift für %s." % column)
		if column_tooltips.get(column, "").strip_edges().is_empty():
			problems.append("column_tooltips braucht eine Erklärung für %s." % column)
		if float(column_widths_px.get(column, 0.0)) <= 0.0:
			problems.append("column_widths_px braucht eine Breite größer als 0 für %s." % column)
	if not ALL_COLUMNS.has(default_sort_column):
		problems.append("default_sort_column ist keine Spalte (%s)." % default_sort_column)
	for property_name: String in [
		"part_indent_px",
		"marker_width_px",
		"section_value_column_px",
		"head_block_min_width_px",
		"chart_height_px",
		"chart_value_axis_px",
		"chart_name_column_px",
		"chart_line_gap_px",
		"chart_marker_hover_px",
		"chart_tick_px",
		"chart_marker_dot_px",
		"chart_stub_width_px",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, float(get(property_name)))
		)
	if chart_value_ticks < 1:
		problems.append("chart_value_ticks muss mindestens 1 sein (ist %d)." % chart_value_ticks)
	if chart_max_time_ticks < 2:
		problems.append(
			"chart_max_time_ticks muss mindestens 2 sein (ist %d)." % chart_max_time_ticks
		)
	if chart_time_steps_s.is_empty():
		problems.append("chart_time_steps_s braucht mindestens einen Schritt.")
	for step in chart_time_steps_s:
		problems.append_array(ConfigChecks.find_positive_problems("chart_time_steps_s", step))
	if expanded_icon == null:
		problems.append("expanded_icon fehlt.")
	if collapsed_icon == null:
		problems.append("collapsed_icon fehlt.")
	problems.append_array(_find_text_problems())
	return problems


func _find_text_problems() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"stage_format": PackedStringArray(["level"]),
		"stage_transformation_format": PackedStringArray(["level", "transformation"]),
		"chart_hover_card_format": PackedStringArray(["card", "level"]),
		"chart_hover_value_format": PackedStringArray(["name", "dps"]),
		"chart_hover_smoothing_format": PackedStringArray(["seconds"]),
	}
	for property_name: String in [
		"title",
		"damage_tab_text",
		"cards_tab_text",
		"heal_tab_text",
		"close_text",
		"head_total_text",
		"head_total_tooltip",
		"head_dps_text",
		"head_dps_tooltip",
		"head_time_text",
		"head_time_tooltip",
		"head_kills_text",
		"head_overkill_text",
		"head_overkill_tooltip",
		"sort_descending_mark",
		"sort_ascending_mark",
		"expand_tooltip",
		"missing_value_text",
		"empty_text",
		"card_time_text",
		"card_name_text",
		"card_rarity_text",
		"card_level_text",
		"cards_hint_text",
		"cards_empty_text",
		"heal_heading_text",
		"heal_source_text",
		"heal_amount_text",
		"heal_hps_text",
		"heal_hps_tooltip",
		"heal_share_text",
		"total_text",
		"heal_empty_text",
		"absorb_heading_text",
		"absorb_tooltip",
		"absorb_amount_text",
		"absorb_empty_text",
		"chart_tab_text",
		"chart_hint_text",
		"chart_empty_text",
		"chart_switch_tooltip",
	]:
		templates[property_name] = PackedStringArray()
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	return problems
