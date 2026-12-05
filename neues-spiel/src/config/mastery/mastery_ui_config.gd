class_name MasteryUiConfig
extends Resource
## Texte und Optik des Talente-Screens (PRD Feuerball-Talentbaum 8.2). Die Knotenzustände sind nie
## nur eine Farbe: Gesperrte Knoten zeigen ein Schloss und ihre Schwelle, gewählte ein Häkchen.

@export_group("Texte")
## Überschrift des Baums; Platzhalter `{name}` (Name der Fähigkeit). Beispiel: "Feuerball-Talente".
@export var tree_title_format: String = "{name}-Talente"
## Die Kills der Fähigkeit; Platzhalter `{kills}` (mit Tausenderpunkt).
@export var kills_format: String = "{kills} Kills"
## Dieselbe Zeile bei genau einem Kill; Platzhalter `{kills}`.
@export var kills_one_format: String = "{kills} Kill"
## Weg zum nächsten Rang; Platzhalter `{remaining}` (fehlende Kills) und `{rank}` (Nummer).
@export var next_rank_format: String = "Noch {remaining} Kills bis Rang {rank}"
## Derselbe Weg, wenn nur noch ein Kill fehlt; Platzhalter wie `next_rank_format`.
@export var next_rank_one_format: String = "Noch {remaining} Kill bis Rang {rank}"
## Text, wenn alle Ränge frei sind.
@export var all_ranks_text: String = "Alle Ränge freigeschaltet"
## Beschriftung eines Rangs; Platzhalter `{rank}`.
@export var rank_label_format: String = "Rang {rank}"
## Schwelle eines gesperrten Knotens; Platzhalter `{kills}`.
@export var locked_format: String = "ab {kills} Kills"
## Knopf, der alle ausgewählten Talente übernimmt.
@export var confirm_button_text: String = "Talente bestätigen"
## Text im gesperrten Knopf, solange nichts geändert ist.
@export var no_changes_text: String = "Keine Änderungen"
## Text im gesperrten Knopf, wenn Gold fehlt; Platzhalter `{gold}` (fehlender Betrag).
@export var missing_gold_format: String = "Es fehlen {gold} Gold"
## Kosten neben dem Knopf, wenn die Auswahl Gold kostet; Platzhalter `{cost}` und `{gold}`
## (Goldstand).
@export var cost_format: String = "Kosten: {cost} Gold · du hast {gold}"
## Überschrift des Fortschritts im Infokasten.
@export var progress_heading: String = "Fortschritt"
## Status eines gewählten Knotens im Detailbereich.
@export var chosen_text: String = "Gewählt"
## Status eines ausgewählten, noch nicht bestätigten Knotens im Detailbereich.
@export var pending_text: String = "Ausgewählt, noch nicht bestätigt"
## Hinweis an einem Talent, das nur mit einem Element wirkt, wenn eine Wechsel-Rune den Zauber in
## ein anderes umwandelt (PRD Elemente und Zustände 6.2); Platzhalter `{element}` (z. B. Feuer).
@export var element_mismatch_format: String = "Wirkt nicht: Dein Zauber ist nicht {element}."
## Hinweis an jedem Talent, wenn ein anderer Zauber im Stab steckt (PRD Kettenblitz/Pulsschlag 4.4);
## Platzhalter `{skill}` (Zauber im Stab) und `{ability}` (Zauber dieses Baums).
@export var other_start_spell_format: String = "Wirkt nicht mit {skill}: nur mit {ability} im Stab."
## Hinweis, solange kein Knoten angeklickt ist.
@export var pick_hint_text: String = "Linksklick wählt ein Talent aus, Rechtsklick wählt es ab."
## Hinweis zum Umskillen unter dem Baum; Platzhalter `{gold}` (Kosten).
@export_multiline var respec_hint_text: String = (
	"Umskillen kostet {gold} Gold je Talent und gilt ab dem nächsten Lauf."
	+ " Talente ohne Verbindung zu deinem Weg wirken nicht."
)
## Hinweis, wenn eine Wahl eine Meisterkarte in den Level-up-Pool bringt (etwa nach dem Umwählen
## auf Rang 4); Platzhalter `{cards}` (Namen der Karten).
@export var master_card_format: String = "Neu im Level-up-Pool: {cards}"
## Text, solange kein Spiel geladen ist.
@export var not_loaded_text: String = "Der Spielstand ist noch nicht geladen."
## Status eines Knotens, zu dem kein Weg führt; Platzhalter `{names}` (Knoten davor).
@export var unreachable_format: String = "Nur erreichbar über: {names}"
## Verbindet die Namen in `unreachable_format`.
@export var names_separator: String = " oder "
## Tooltip eines leeren Platzes im Baum.
@export var empty_slot_text: String = "Leerer Platz für ein künftiges Talent"

@export_group("Zauber-Leiste")
## Überschrift der Leiste links mit einem Eintrag je Zauber (PRD Talentbäume der Zauber 8).
@export var spell_list_heading: String = "Zauber"
## Dritte Zeile eines bekannten Zaubers mit Baum (unter den Kills, `kills_format`); Platzhalter
## `{rank}` (nächster Rang) und `{threshold}` (seine Kill-Schwelle mit Tausenderpunkt).
@export var spell_next_rank_format: String = "Rang {rank} ab {threshold}"
## Dritte Zeile, wenn alle Ränge des Zaubers frei sind.
@export var spell_all_ranks_text: String = "Alle Ränge frei"
## Dritte Zeile eines Zaubers, der noch keinen Baum hat.
@export var spell_pending_text: String = "Talente folgen"
## Name eines Zaubers, dessen Fertigkeits-Rune der Spieler noch nie hatte (hinter dem Schloss).
@export var unknown_spell_name: String = "???"
## Zweite Zeile eines solchen Zaubers (statt Kills und Rang).
@export var unknown_spell_text: String = "Rune noch nicht gefunden"
## Tooltip eines solchen Zaubers; nennt den Zauber nicht.
@export var unknown_spell_tooltip: String = (
	"Hattest du die Fertigkeits-Rune dieses Zaubers einmal," + " stehen hier seine Talente."
)
## Text statt des Baums bei einem Zauber ohne Baum; Platzhalter `{name}` (Zauber).
@export_multiline var pending_tree_format: String = (
	"Die Talente für {name} folgen." + " Deine Kills zählen schon jetzt für seinen Baum."
)
## Breite der Leiste in Pixeln (größer als 0); längere Texte brechen um. Schmal, damit Leiste,
## Baum und Infokasten auch bei 130 % UI-Größe nebeneinander passen.
@export var spell_list_width_px: float = 170.0
## Höhe eines Eintrags in Pixeln (mindestens 44, damit er gut zu treffen ist).
@export var spell_entry_min_height_px: float = 60.0
## Breite des Streifens in der Akzentfarbe des Zaubers am linken Rand eines Eintrags in Pixeln
## (größer als 0); der gewählte Eintrag bekommt den doppelten.
@export var spell_accent_width_px: float = 4.0
## Abstand der Texte zum Rand eines Eintrags in Pixeln.
@export var spell_entry_padding_px: float = 10.0

@export_group("Ergebnis-Bildschirm")
## Kills am Lauf- oder Kampfende; Platzhalter `{name}` (Fähigkeit), `{gained}` (in diesem Lauf)
## und `{total}` (insgesamt, mit Tausenderpunkt).
@export var result_kills_format: String = "{name}-Kills: +{gained} (gesamt {total})"
## Hinweis auf einen neuen Rang; Platzhalter `{rank}`.
@export var new_rank_format: String = "Neuer Rang verfügbar: Rang {rank}!"
## Hinweis auf einen neuen Rang eines weiteren Zaubers (gebundener Zauber, PRD Talentbäume der
## Zauber 8); Platzhalter `{name}` (Zauber) und `{rank}`.
@export var other_new_rank_format: String = "{name}: neuer Rang {rank} verfügbar!"
## Knopf zum Talente-Screen.
@export var to_talents_button_text: String = "Zu den Talenten"

@export_group("Vorschau der Formen")
## Die kleine, laufende Vorschau eines Form-Talents im Infokasten (PRD Talentbäume der Zauber 8);
## leer = keine Vorschau.
@export var form_preview: TalentFormPreviewConfig

@export_group("Dev-Werkzeuge")
## Kills je Klick auf den Dev-Knopf (nur im Debug-Build, größer als 0).
@export var dev_kill_step: int = 200
## Knopf, der die eingeklappte Zeile der Dev-Werkzeuge öffnet.
@export var dev_toggle_text: String = "Debug-Werkzeuge"
## Dev-Knopf: Kills gutschreiben; Platzhalter `{kills}`.
@export var dev_add_kills_format: String = "Dev: +{kills} Kills"
## Dev-Knopf: alle Ränge freischalten.
@export var dev_unlock_all_text: String = "Dev: alle Ränge frei"
## Dev-Knopf: Fortschritt der Fähigkeit zurücksetzen.
@export var dev_reset_text: String = "Dev: zurücksetzen"

@export_group("Symbole")
## Zeichen eines gesperrten Knotens (zusätzlich zur Farbe).
@export var lock_symbol: String = "🔒"
## Zeichen eines gewählten Knotens (zusätzlich zur Farbe).
@export var chosen_symbol: String = "✓"
## Zeichen eines ausgewählten, noch nicht bestätigten Knotens.
@export var pending_symbol: String = "+"

@export_group("Glyphe")
## Seitenlänge eines Knotens in Pixeln (mindestens 44, damit er gut zu treffen ist).
@export var node_size_px: float = 64.0
## Schriftgröße des Symbols im Knoten in Pixeln (größer als 0).
@export var node_font_size: int = 30
## Abstand des Symbols zum Rand des Knotens in Pixeln.
@export var node_icon_margin_px: float = 7.0
## Eckenradius eines eckigen Knotens in Pixeln.
@export var node_square_radius_px: int = 12
## Größe des Leuchtens um einen gewählten Knoten in Pixeln.
@export var node_glow_px: int = 9
## Schriftgröße des Abzeichens (Schloss, Häkchen) am Knoten in Pixeln (größer als 0).
@export var badge_font_size: int = 16
## Durchmesser des Abzeichens in Pixeln (größer als 0).
@export var badge_size_px: float = 24.0
## Durchmesser eines leeren Platzes in Pixeln (größer als 0).
@export var empty_slot_size_px: float = 46.0
## Schriftgröße der Rang-Beschriftung am linken Rand in Pixeln (größer als 0).
@export var rank_label_font_size: int = 15
## Mindestgröße der Glyphe in Pixeln (die Positionen der Knoten sind Anteile davon).
@export var glyph_min_size: Vector2 = Vector2(960.0, 880.0)
## Breite der Verbindungslinien in Pixeln.
@export var line_width_px: float = 3.0
## Abstand der Linien zum Rand eines Knotens in Pixeln.
@export var line_gap_px: float = 5.0
## Länge der Pfeilspitzen in Pixeln (größer als 0).
@export var arrow_size_px: float = 11.0
## Farbe einer Linie zu einem gesperrten Rang.
@export var line_color: Color = Color(0.52, 0.46, 0.42, 1.0)
## Farbe einer Linie von einem gewählten zu einem wählbaren Knoten (je Baum aus seinem
## `MasteryGlyphLayout`, `with_tree_colors`).
@export var line_open_color: Color = Color(0.85, 0.66, 0.3, 1.0)
## Farbe einer Linie zwischen gewählten Knoten.
@export var line_active_color: Color = Color(1.0, 0.55, 0.15, 1.0)

@export_group("Knotenfarben")
## Rahmen eines gesperrten Knotens.
@export var locked_color: Color = Color(0.4, 0.4, 0.42, 1.0)
## Rahmen eines wählbaren Knotens.
@export var available_color: Color = Color(1.0, 0.82, 0.4, 1.0)
## Rahmen eines gewählten Knotens (Feuerfarbe).
@export var chosen_color: Color = Color(1.0, 0.45, 0.1, 1.0)
## Rahmen einer nicht gewählten Alternative.
@export var alternative_color: Color = Color(0.45, 0.38, 0.32, 1.0)
## Ring eines leeren Platzes.
@export var empty_slot_color: Color = Color(0.48, 0.46, 0.45, 1.0)
## Farbe der Rang-Beschriftung am linken Rand.
@export var rank_label_color: Color = Color(0.86, 0.8, 0.72, 1.0)
## Abgedunkelte Spur unter der Rang-Beschriftung; die Deckkraft muss der Schrift auch auf weißem
## Grund mindestens 4,5 : 1 Kontrast geben.
@export var rank_label_track_color: Color = Color(0.0, 0.0, 0.0, 0.72)
## Innenabstand der Spur um die Rang-Beschriftung in Pixeln.
@export var rank_label_track_padding_px: float = 6.0
## Schrift des Abzeichens am Knoten.
@export var badge_text_color: Color = Color(1.0, 0.95, 0.85, 1.0)
## Hintergrund eines Knotens.
@export var node_background_color: Color = Color(0.1, 0.07, 0.06, 1.0)
## Deckkraft eines gesperrten Knotens und einer Alternative (0 bis 1), damit sie zurücktreten.
@export var dimmed_alpha: float = 0.85
## Rahmenbreite eines Knotens in Pixeln.
@export var node_border_px: int = 3

@export_group("Puls")
## Dauer eines Pulses eines wählbaren Knotens in Sekunden (hin und zurück).
@export var pulse_period_s: float = 1.6
## Geringste Deckkraft im Puls (0 bis 1); 1 = kein Puls.
@export var pulse_min_alpha: float = 0.65


## Eine Kopie mit den Farben eines Baums (gewählt, wählbar, Pfeile; PRD Talentbäume der Zauber 8):
## Jeder Baum leuchtet in der Akzentfarbe seines Zaubers.
func with_tree_colors(layout: MasteryGlyphLayout) -> MasteryUiConfig:
	var colored := duplicate() as MasteryUiConfig
	colored.chosen_color = layout.chosen_color
	colored.available_color = layout.available_color
	colored.line_open_color = layout.line_open_color
	colored.line_active_color = layout.line_active_color
	return colored


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"tree_title_format": PackedStringArray(["name"]),
		"kills_format": PackedStringArray(["kills"]),
		"kills_one_format": PackedStringArray(["kills"]),
		"next_rank_format": PackedStringArray(["remaining", "rank"]),
		"next_rank_one_format": PackedStringArray(["remaining", "rank"]),
		"rank_label_format": PackedStringArray(["rank"]),
		"locked_format": PackedStringArray(["kills"]),
		"all_ranks_text": PackedStringArray(),
		"confirm_button_text": PackedStringArray(),
		"no_changes_text": PackedStringArray(),
		"missing_gold_format": PackedStringArray(["gold"]),
		"cost_format": PackedStringArray(["cost", "gold"]),
		"progress_heading": PackedStringArray(),
		"dev_toggle_text": PackedStringArray(),
		"pending_text": PackedStringArray(),
		"chosen_text": PackedStringArray(),
		"pick_hint_text": PackedStringArray(),
		"element_mismatch_format": PackedStringArray(["element"]),
		"other_start_spell_format": PackedStringArray(["skill", "ability"]),
		"respec_hint_text": PackedStringArray(["gold"]),
		"master_card_format": PackedStringArray(["cards"]),
		"not_loaded_text": PackedStringArray(),
		"empty_slot_text": PackedStringArray(),
		"unreachable_format": PackedStringArray(["names"]),
		"names_separator": PackedStringArray(),
		"result_kills_format": PackedStringArray(["name", "gained", "total"]),
		"new_rank_format": PackedStringArray(["rank"]),
		"other_new_rank_format": PackedStringArray(["name", "rank"]),
		"to_talents_button_text": PackedStringArray(),
		"dev_add_kills_format": PackedStringArray(["kills"]),
		"dev_unlock_all_text": PackedStringArray(),
		"dev_reset_text": PackedStringArray(),
		"lock_symbol": PackedStringArray(),
		"chosen_symbol": PackedStringArray(),
		"pending_symbol": PackedStringArray(),
		"spell_list_heading": PackedStringArray(),
		"spell_next_rank_format": PackedStringArray(["rank", "threshold"]),
		"spell_all_ranks_text": PackedStringArray(),
		"spell_pending_text": PackedStringArray(),
		"unknown_spell_name": PackedStringArray(),
		"unknown_spell_text": PackedStringArray(),
		"unknown_spell_tooltip": PackedStringArray(),
		"pending_tree_format": PackedStringArray(["name"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	if node_size_px < 44.0:
		problems.append("node_size_px muss mindestens 44 sein (ist %s)." % node_size_px)
	if spell_entry_min_height_px < 44.0:
		problems.append(
			(
				"spell_entry_min_height_px muss mindestens 44 sein (ist %s)."
				% spell_entry_min_height_px
			)
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("spell_accent_width_px", spell_accent_width_px)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("spell_list_width_px", spell_list_width_px)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("spell_entry_padding_px", spell_entry_padding_px)
	)
	problems.append_array(ConfigChecks.find_positive_problems("node_font_size", node_font_size))
	problems.append_array(ConfigChecks.find_positive_problems("dev_kill_step", dev_kill_step))
	for property_name: String in [
		"badge_font_size",
		"badge_size_px",
		"empty_slot_size_px",
		"rank_label_font_size",
		"arrow_size_px",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	for property_name: String in [
		"node_icon_margin_px",
		"node_square_radius_px",
		"node_glow_px",
		"line_gap_px",
		"rank_label_track_padding_px",
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(property_name, get(property_name))
		)
	problems.append_array(ConfigChecks.find_positive_problems("glyph_min_size.x", glyph_min_size.x))
	problems.append_array(ConfigChecks.find_positive_problems("glyph_min_size.y", glyph_min_size.y))
	problems.append_array(ConfigChecks.find_positive_problems("line_width_px", line_width_px))
	problems.append_array(ConfigChecks.find_range_problems("dimmed_alpha", dimmed_alpha, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_non_negative_problems("node_border_px", node_border_px))
	problems.append_array(ConfigChecks.find_positive_problems("pulse_period_s", pulse_period_s))
	problems.append_array(
		ConfigChecks.find_range_problems("pulse_min_alpha", pulse_min_alpha, 0.0, 1.0)
	)
	problems.append_array(_find_track_problems())
	if form_preview != null:
		for preview_problem in form_preview.validate():
			problems.append("form_preview: %s" % preview_problem)
	return problems


## Die Rang-Beschriftung braucht auf der Spur mindestens 4,5 : 1, auch über einem weißen Grund.
func _find_track_problems() -> Array[String]:
	var track := Color.WHITE.lerp(Color(rank_label_track_color, 1.0), rank_label_track_color.a)
	var text_luminance := rank_label_color.srgb_to_linear().get_luminance()
	var track_luminance := track.srgb_to_linear().get_luminance()
	var contrast := (
		(maxf(text_luminance, track_luminance) + 0.05)
		/ (minf(text_luminance, track_luminance) + 0.05)
	)
	if contrast >= 4.5:
		return [] as Array[String]
	return (
		["rank_label_track_color gibt der Rang-Beschriftung nur %.1f : 1 Kontrast." % contrast]
		as Array[String]
	)
