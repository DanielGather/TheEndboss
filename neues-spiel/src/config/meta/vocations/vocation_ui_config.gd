class_name VocationUiConfig
extends Resource
## Texte, Maße, Farben und Zeiten des Berufungs-Fensters (PRD Berufungen und Passivbaum 4.5,
## Etappe 4): Kopfzeile mit Punkten und „Nächster Punkt“, Auswahl aus drei Karten, Wahl-Moment,
## Baum der Berufung, Wechsel mit Rückfrage. Namen, Texte und Farben der Berufungen selbst stehen im
## `VocationCatalog`.

@export_group("Kopfzeile")
## Titel oben links.
@export var title_text: String = "Berufung"
## Beschriftung des Knopfs, der das Fenster schließt.
@export var back_button_text: String = "← Zurück (Esc)"
## Text, solange kein Spiel geladen ist.
@export var not_loaded_text: String = "Kein Spiel geladen."
## Freie Punkte, groß in der Mitte. Platzhalter: {free}.
@export var points_format: String = "{free} Berufungspunkte frei"
## Dieselbe Zeile bei genau einem freien Punkt. Platzhalter: {free}.
@export var points_one_format: String = "{free} Berufungspunkt frei"
## Darunter: verdiente Punkte und Obergrenze. Platzhalter: {earned}, {max}.
@export var earned_format: String = "{earned} von höchstens {max} verdient"
## Woher der nächste Punkt kommt (Boss schon besiegt, jetzt mit mehr Bedingungen). Platzhalter:
## {boss}, {conditions}.
@export var next_point_format: String = "Nächster Punkt: {boss} {conditions}"
## Woher der nächste Punkt kommt (noch kein Sieg über den Boss). Platzhalter: {boss}.
@export var next_point_single_format: String = "Nächster Punkt: {boss} besiegen"
## Woher der nächste Punkt kommt, wenn nur noch gesperrte Bosse Punkte geben (erst
## freischalten). Platzhalter: {boss}.
@export
var next_point_locked_format: String = "Nächster Punkt: {boss} (noch gesperrt, erst freischalten)"
## Statt „Nächster Punkt“, wenn alle vergebbaren Punkte verdient sind.
@export var all_points_text: String = "Alle Berufungspunkte verdient."

@export_group("Gesperrt")
## Überschrift, solange die Berufungen gesperrt sind.
@export var locked_title_text: String = "Noch gesperrt"

@export_group("Auswahl")
## Überschrift der Auswahl.
@export var choose_title_text: String = "Wähle deine Berufung"
## Satz unter der Überschrift (erste Wahl).
@export_multiline var choose_subtitle_text: String = ""
## Überschrift beim Wechsel.
@export var change_title_text: String = "Berufung wechseln"
## Satz unter der Überschrift beim Wechsel. Platzhalter: {cost}.
@export_multiline var change_subtitle_text: String = ""
## Zeile je Kernregel auf der Karte. Platzhalter: {name}, {summary}.
@export var core_rule_format: String = "{name}: {summary}"
## Überschrift über den Kernregeln auf der Karte.
@export var core_rules_heading_text: String = "Kernregeln (eine davon)"
## Marke auf der Karte der aktuellen Berufung (beim Wechsel).
@export var current_badge_text: String = "Aktuell"
## Hauptaktion ohne gewählte Karte (gesperrt).
@export var pick_first_text: String = "Wähle eine Karte"
## Hauptaktion der ersten Wahl. Platzhalter: {name}.
@export var choose_button_format: String = "{name} wählen"
## Hauptaktion beim Wechsel. Platzhalter: {name}, {cost}.
@export var change_button_format: String = "{name} wählen · {cost} Schwarzglut"
## Hauptaktion beim Wechsel, wenn die aktuelle Berufung gewählt ist (gesperrt).
@export var already_current_text: String = "Das ist deine Berufung"
## Grund, wenn Schwarzglut fehlt. Platzhalter: {owned}, {cost}.
@export var no_currency_format: String = "Du hast {owned} von {cost} Schwarzglut."
## Knopf, der den Wechsel abbricht.
@export var cancel_change_text: String = "Abbrechen"
## Hinweis unter der Auswahl (Tastatur).
@export var choose_hint_text: String = ""

@export_group("Rückfrage")
## Titel der Rückfrage vor dem Wechsel.
@export var confirm_title_text: String = "Berufung wechseln?"
## Text der Rückfrage. Platzhalter: {old}, {new}, {cost}.
@export_multiline var confirm_body_format: String = ""
## Knopf, der den Wechsel bestätigt.
@export var confirm_button_text: String = "Wechseln"
## Knopf, der die Rückfrage schließt.
@export var confirm_cancel_text: String = "Abbrechen"

@export_group("Baum")
## Knopf im Baum, der zum Wechsel führt. Platzhalter: {cost}.
@export var open_change_format: String = "Berufung wechseln ({cost} Schwarzglut)"
## Hinweis unter dem Baum.
@export var tree_hint_text: String = ""
## Marke unter einer Kernregel.
@export var core_badge_text: String = "Kernregel"
## Tooltip-Zeile eines vergebenen Knotens.
@export var node_allocated_text: String = "Vergeben – Rechtsklick nimmt ihn zurück."
## Tooltip-Zeile eines vergebbaren Knotens.
@export var node_available_text: String = "Klick vergibt einen Punkt."
## Grund an der gesperrten Kernregel. Platzhalter: {core} (Name der vergebenen Kernregel).
@export var core_locked_format: String = ""

@export_group("Maße")
## Mindestgröße einer Auswahl-Karte in Pixeln der Basisauflösung. Die Breite ist die schmalste
## Karte: Sechs Karten müssen auch bei 130 % UI-Größe nebeneinander passen; ist mehr Platz, werden
## sie breiter.
@export var card_min_size: Vector2 = Vector2(270, 440)
## Durchmesser des Zeichens auf der Karte in Pixeln. Klein genug, dass bei 1280×720 und 130 %
## UI-Größe beide Kernregeln ohne Scrollen zu sehen sind.
@export var emblem_size_px: float = 90.0
## Radius eines kleinen Knotens im Baum in Pixeln.
@export var node_radius_px: float = 28.0
## Radius einer Kernregel im Baum in Pixeln.
@export var core_radius_px: float = 46.0
## Größter Abstand zweier Reihen des Baums in Pixeln (schrumpft, wenn das Fenster niedriger ist).
@export var row_gap_px: float = 150.0
## Seitlicher Abstand der beiden Äste von der Mitte in Pixeln.
@export var branch_offset_px: float = 300.0
## Breite der Verbindungslinien in Pixeln.
@export var line_width_px: float = 4.0
## Breite der Beschriftung unter einem Knoten in Pixeln.
@export var node_label_width_px: float = 260.0
## Breite der Beschriftung über einer Kernregel in Pixeln.
@export var core_label_width_px: float = 380.0

@export_group("Karten")
## Fläche einer Auswahl-Karte.
@export var card_color: Color = Color(0.07, 0.07, 0.09, 0.96)
## Rand einer Karte, die nicht gewählt ist.
@export var card_border_color: Color = Color(0.25, 0.25, 0.3, 1.0)
## Randbreite einer nicht gewählten Karte in Pixeln.
@export var card_border_px: int = 2
## Randbreite der gewählten Karte in Pixeln (in ihrer Akzentfarbe).
@export var selected_border_px: int = 4
## Größe des Scheins um die gewählte Karte in Pixeln.
@export var selected_glow_px: int = 22
## Rundung der Kartenecken in Pixeln.
@export var card_corner_px: int = 14

@export_group("Farben")
## Linien und Ränder nicht vergebener Knoten.
@export var idle_color: Color = Color(0.42, 0.42, 0.48, 1.0)
## Füllung eines Knotens, der sich (noch) nicht vergeben lässt.
@export var blocked_fill_color: Color = Color(0.12, 0.12, 0.14, 1.0)
## Linie, die eine gesperrte Kernregel durchstreicht.
@export var strike_color: Color = Color(0.85, 0.3, 0.3, 1.0)
## Grundfarbe des Hintergrunds (ohne Akzent).
@export var backdrop_base_color: Color = Color(0.03, 0.03, 0.04, 1.0)
## Stärke des Akzents im Hintergrund, solange eine Karte nur ausgewählt ist (0 bis 1).
@export_range(0.0, 1.0) var preview_tint: float = 0.35

@export_group("Wahl-Moment")
## Dauer des ganzen Moments in Sekunden (Klick oder Esc überspringt ihn).
@export var show_duration_s: float = 2.2
## So lange tritt die gewählte Karte vor (Sekunden).
@export var rise_s: float = 0.55
## So groß wird die gewählte Karte (1 = unverändert).
@export var chosen_card_scale: float = 1.12
## So sichtbar bleiben die anderen Karten (0 = ganz weg).
@export_range(0.0, 1.0) var faded_alpha: float = 0.12
## So viele Funken sprühen aus der gewählten Karte.
@export var spark_count: int = 90
## Anfangstempo der Funken in Pixeln je Sekunde.
@export var spark_speed_px: float = 420.0
## Lebensdauer eines Funkens in Sekunden.
@export var spark_life_s: float = 1.4
## Radius des Lichts hinter der Karte in Pixeln.
@export var light_radius_px: float = 520.0
## Helligkeit des Lichtblitzes (0 bis 1).
@export_range(0.0, 1.0) var flash_strength: float = 0.75
## Helligkeit des Lichtblitzes mit „Blitzen verringern“ (0 bis 1).
@export_range(0.0, 1.0) var reduced_flash_strength: float = 0.2
## Ton des Moments.
@export var chosen_sound: SoundEvent.Id = SoundEvent.Id.LEGENDARY_CARD

@export_group("Dev-Werkzeuge")
## Knopf, der die Dev-Werkzeuge auf- und zuklappt (nur im Debug-Build).
@export var dev_toggle_text: String = "Debug-Werkzeuge"
## Dev: erster Sieg über den Boss der Freischaltung (schreibt den Boss-Rekord).
@export var dev_unlock_text: String = "Dev: Berufung freischalten"
## Dev: der Sieg, der den nächsten Berufungspunkt gibt (schreibt den Boss-Rekord).
@export var dev_add_point_text: String = "Dev: +1 Berufungspunkt"
## Dev: so viel Schwarzglut, wie ein Wechsel kostet. Platzhalter: {count}.
@export var dev_add_black_ember_format: String = "Dev: +{count} Schwarzglut"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for text_name: String in [
		"title_text",
		"back_button_text",
		"not_loaded_text",
		"points_format",
		"points_one_format",
		"earned_format",
		"next_point_format",
		"next_point_single_format",
		"next_point_locked_format",
		"all_points_text",
		"locked_title_text",
		"choose_title_text",
		"change_title_text",
		"core_rule_format",
		"current_badge_text",
		"pick_first_text",
		"choose_button_format",
		"change_button_format",
		"already_current_text",
		"no_currency_format",
		"cancel_change_text",
		"confirm_title_text",
		"confirm_body_format",
		"confirm_button_text",
		"confirm_cancel_text",
		"open_change_format",
		"tree_hint_text",
		"core_badge_text",
		"core_locked_format",
		"dev_toggle_text",
		"dev_unlock_text",
		"dev_add_point_text"
	]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s fehlt." % text_name)
	if not next_point_format.contains("{conditions}"):
		problems.append("next_point_format braucht {conditions}.")
	if not dev_add_black_ember_format.contains("{count}"):
		problems.append("dev_add_black_ember_format braucht {count}.")
	for size_name: String in [
		"emblem_size_px",
		"node_radius_px",
		"core_radius_px",
		"row_gap_px",
		"branch_offset_px",
		"line_width_px",
		"node_label_width_px",
		"core_label_width_px",
		"show_duration_s",
		"rise_s",
		"spark_speed_px",
		"spark_life_s",
		"light_radius_px"
	]:
		if float(get(size_name)) <= 0.0:
			problems.append("%s muss größer als 0 sein (ist %s)." % [size_name, get(size_name)])
	if card_min_size.x <= 0.0 or card_min_size.y <= 0.0:
		problems.append("card_min_size muss größer als 0 sein (ist %s)." % card_min_size)
	if core_radius_px < node_radius_px:
		problems.append("core_radius_px muss mindestens node_radius_px sein.")
	if rise_s > show_duration_s:
		problems.append("rise_s darf nicht länger als show_duration_s sein.")
	if chosen_card_scale < 1.0:
		problems.append("chosen_card_scale muss mindestens 1 sein (ist %s)." % chosen_card_scale)
	if spark_count < 0:
		problems.append("spark_count darf nicht negativ sein (ist %d)." % spark_count)
	return problems
