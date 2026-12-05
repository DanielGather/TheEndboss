class_name PassiveTreeUiConfig
extends Resource
## Aussehen und Texte des Passivbaums im Profil (Wunsch von Daniel vom 15.11.2026: so wie die
## Bilder eines Atlas-Baums: dunkler Grund, goldene Ringe, große Knoten mit leuchtendem Kern auf
## einer Scheibe, Schlüsselknoten mit Zacken). Farben nach der Palette „Card & Board Game“ aus
## ui-ux-pro-max (Navy-Grund, Gold-Akzent).

@export_group("Texte")
## Überschrift des Felds im Charakter-Fenster.
@export var character_title_text: String = "Charakter-Level"
## Überschrift der Seite.
@export var title_text: String = "Passivbaum"
## Level und EP; Platzhalter `{level}`, `{xp}`, `{needed}`.
@export var level_format: String = "Level {level} · {xp} / {needed} EP"
## Auf dem höchsten Level; Platzhalter `{level}`.
@export var max_level_format: String = "Level {level} · höchstes Level"
## Freie Punkte; Platzhalter `{free}` und `{total}`.
@export var points_format: String = "{free} / {total} Punkte frei"
## Freie Punkte im Charakter-Fenster; nennt, wofür sie sind. Platzhalter `{free}` und `{total}`.
@export var character_points_format: String = "{free} / {total} Passivpunkte frei"
## Knopf neben den freien Punkten im Charakter-Fenster, öffnet den Passivbaum.
@export var open_passive_tree_text: String = "Passivbaum ›"
## Bedienung unter dem Baum.
@export var hint_text: String = (
	"Linksklick: den Weg dorthin vergeben · Rechtsklick: zurücknehmen · Ziehen: verschieben"
	+ " · Mausrad: Zoom"
)
## Lupe rechts im leeren Suchfeld (PRD GUI-Untermenüs P11); mit Text steht dort das Kreuz zum
## Leeren.
@export var search_icon: Texture2D
## Platzhalter im leeren Suchfeld.
@export var search_placeholder_text: String = "Name oder Wirkung suchen"
## Die Zahl der Treffer neben dem Suchfeld. Platzhalter: {count}.
@export var search_hits_format: String = "{count} Treffer"
## Neben dem Suchfeld, wenn nichts passt (mit einem Vorschlag, was sich suchen lässt).
@export var search_no_hits_text: String = "Keine Treffer. Versuch „Leben“, „Krit“ oder „Geschoss“."
## Die Knöpfe für die Ansicht.
@export var zoom_out_button_text: String = "Kleiner"
@export var zoom_in_button_text: String = "Größer"
@export var to_start_button_text: String = "Zum Start"
## Im Infokasten eines nicht angrenzenden Knotens. Platzhalter: {count} = nötige Punkte.
@export var path_points_format: String = "Weg dorthin: {count} Punkte"
## Dasselbe, wenn die freien Punkte nicht reichen. Platzhalter: {count}, {free}.
@export var path_points_missing_format: String = "Weg dorthin: {count} Punkte (frei: {free})"
## Die Wert-Vorschau im Infokasten. Platzhalter: {value} = Änderung mit Vorzeichen.
@export var preview_power_format: String = "Stärke {value}"
@export var preview_dps_format: String = "Schaden pro Sekunde {value} %"
@export var preview_ehp_format: String = "Effektives Leben {value} %"
## Im Infokasten einer Fassung ohne Relikt.
@export var socket_empty_text: String = "Leer. Der Juwelier prägt hier ein 1×1-Relikt."
## Im Infokasten einer Fassung mit Relikt. Platzhalter: {relic} = Name und Wurf.
@export var socket_relic_format: String = "Relikt: {relic}"
## Level-up auf dem Ergebnis-Bildschirm; Platzhalter `{level}`, `{gained}`, `{points}`.
@export var level_up_result_format: String = "Level-up! Level {level} - freie Punkte: {points}"
## Knopf auf dem Ergebnis-Bildschirm.
@export var to_passive_tree_button_text: String = "Zum Passivbaum"
## Knopf oben links, der das Vollbild des Baums schließt (wie Esc).
@export var back_button_text: String = "← Zurück (Esc)"
## Ohne Spielstand.
@export var not_loaded_text: String = "Noch kein Spielstand geladen."
## Art im Infokasten.
@export var kind_small_text: String = "Kleiner Knoten"
@export var kind_notable_text: String = "Großer Knoten"
@export var kind_keystone_text: String = "Schlüsselknoten"
@export var kind_start_text: String = "Start"
@export var kind_way_text: String = "Wegknoten"
@export var kind_socket_text: String = "Fassung"
## Zustand im Infokasten.
@export var state_allocated_text: String = "Vergeben (Rechtsklick nimmt zurück)"
@export var state_reachable_text: String = "Linksklick vergibt einen Punkt"
@export var state_locked_text: String = "Noch nicht erreichbar"
## Eine Zeile eines Bonus; Platzhalter `{stat}` und `{value}` (mit Vorzeichen, z. B. „-40 %“).
@export var bonus_line_format: String = "{value} {stat}"

@export_group("Meisterschaften")
## Überschrift der Leiste rechts neben dem Baum (PRD Berufungen und Passivbaum 5.4, Etappe 8).
@export var specialization_title_text: String = "Meisterschaften"
## Erklärung unter der Überschrift der Leiste.
@export var specialization_hint_text: String = (
	"Ein vergebener großer Knoten öffnet sein Thema. Die Wahl kostet nichts und lässt sich"
	+ " jederzeit ändern."
)
## Zustand eines Themas ohne vergebenen großen Knoten (sagt, was fehlt).
@export var specialization_locked_text: String = "Gesperrt: Vergib einen großen Knoten des Themas."
## Infokasten eines gesperrten Themas. Platzhalter: {names} = die großen Knoten des Themas.
@export var specialization_locked_tooltip_format: String = "Große Knoten des Themas: {names}"
## Zustand eines offenen Themas ohne Wahl.
@export var specialization_open_text: String = "Offen: Wähle eine Meisterschaft."
## Zustand eines Themas mit wirkender Wahl. Platzhalter: {name} = die Meisterschaft.
@export var specialization_chosen_format: String = "Gewählt: {name}"
## Zustand einer gespeicherten Wahl, die ruht. Platzhalter: {name} = die Meisterschaft.
@export var specialization_dormant_format: String = "Ruht: {name} (kein großer Knoten vergeben)"
## Zusatz an einer Meisterschaft, die nur im Dungeon wirkt
## (`PassiveSpecializationDef.dungeon_only`).
@export var specialization_dungeon_only_text: String = "Nur im Dungeon"
## Infokasten eines großen Knotens: sein Thema. Platzhalter: {theme}.
@export var specialization_notable_format: String = "Meisterschaft: Thema {theme}"
## Infokasten eines großen Knotens, dessen Thema noch keine Wahl hat.
@export var specialization_pending_text: String = "Wahl offen: rechts in der Leiste, kostenlos."
## Zeichen der Kopfzeile einer aufgeklappten Karte (Lucide „chevron-down“).
@export var specialization_expanded_icon: Texture2D
## Zeichen der Kopfzeile einer zugeklappten Karte (Lucide „chevron-right“).
@export var specialization_collapsed_icon: Texture2D
## Mindestbreite der Leiste in Pixeln (mindestens 200). Beispiel: 340.
@export var specialization_bar_min_width: float = 340.0
## Hintergrund einer Karte der Leiste (ein Thema).
@export var specialization_card_color: Color = Color("141c2b")
## Hintergrund der gewählten Meisterschaft.
@export var specialization_chosen_color: Color = Color("22304a")
## Breite des Streifens in der Akzentfarbe des Themas am linken Rand einer Karte, in Pixeln.
## Beispiel: 4.
@export var specialization_accent_width: int = 4
## Breite des Rahmens in der Akzentfarbe um die gewählte Meisterschaft, in Pixeln. Beispiel: 2.
@export var specialization_chosen_border_width: int = 2
## Größe des Zeichens „Wahl offen“ am großen Knoten, als Anteil seines Radius (größer als 0).
## Beispiel: 0,42.
@export var specialization_marker_scale: float = 0.42
## So oft je Sekunde pulsiert das Zeichen „Wahl offen“ (mit „Animationen reduzieren“ nicht).
## Beispiel: 1,2.
@export var specialization_marker_pulse_hz: float = 1.2

@export_group("Sektor-Zähler")
## Erste Zeile des Zählers je Sektor am Außenrand (PRD 5.5). Platzhalter: {points} (halbe Punkte
## als „12,5“).
@export var sector_points_format: String = "{points} Punkte"
## Dieselbe Zeile bei genau einem Punkt. Platzhalter: {points}.
@export var sector_points_one_format: String = "{points} Punkt"
## Zwischen den Punkten und dem Bonus der erreichten Schwelle.
@export var sector_bonus_separator: String = " · "
## Zweite Zeile: die nächste Schwelle. Platzhalter: {min} = Punkte, {bonus} = was sie gibt.
@export var sector_next_format: String = "Ab {min}: {bonus}"
## Zweite Zeile, wenn alle Schwellen des Sektors erreicht sind.
@export var sector_max_text: String = "Alle Schwellen erreicht"
## Schriftgröße des Zählers in Pixeln bei Zoom 1. Beispiel: 34.
@export var sector_counter_font_size: int = 34
## Kleiner wird die Schrift des Zählers nicht, in Pixeln. Beispiel: 15.
@export var sector_counter_min_font_size: int = 15
## Deckkraft der zweiten Zeile des Zählers (0 bis 1); die erste ist voll.
@export var sector_next_alpha: float = 0.7
## Radius einer Raute für eine Schwelle (gefüllt = erreicht), in Einheiten. Beispiel: 12.
@export var sector_pip_radius: float = 12.0
## Wert-Vorschau: eine Schwelle, die der Weg neu erreicht. Platzhalter: {zone}, {min}, {bonus}.
@export var threshold_preview_format: String = "Sektor-Schwelle {zone} ab {min}: {bonus}"
## Wert-Vorschau: Hinweis unter den neu erreichten Schwellen.
@export var threshold_preview_note_text: String = "Wirkt im Kampf, zählt aber nicht zur Stärke."

@export_group("Dev-Werkzeuge")
## So viele Kills schreibt der Dev-Knopf gut (nur im Debug-Build; mindestens 1). Beispiel: 100.
@export var dev_kill_step: int = 100
## Knopf, der die eingeklappte Zeile der Dev-Werkzeuge unter dem Baum öffnet.
@export var dev_toggle_text: String = "Debug-Werkzeuge"
## Beschriftung des Dev-Knopfs; Platzhalter `{kills}`.
@export var dev_add_kills_format: String = "Dev: +{kills} Kills"
## Beschriftung des Dev-Knopfs, der das höchste Level und damit alle Passivpunkte gibt.
@export var dev_all_points_text: String = "Dev: alle Passivpunkte"

@export_group("Größen")
## Radien der Knoten in Einheiten des Baums.
@export var start_radius: float = 40.0
@export var small_radius: float = 17.0
@export var notable_radius: float = 32.0
@export var keystone_radius: float = 36.0
## Radius eines Wegknotens in Einheiten. Beispiel: 13.
@export var way_radius: float = 13.0
## Halbe Kantenlänge einer Fassung in Einheiten. Beispiel: 20.
@export var socket_radius: float = 20.0
## So viel größer als der große Knoten ist seine Scheibe (größer als 1). Beispiel: 3,2.
@export var notable_plate_scale: float = 3.2
## Halbe Länge der großen Fassung als Vielfaches ihrer halben Breite (`socket_radius`;
## mindestens 1).
## Beispiel: 1,7.
@export var large_socket_length: float = 1.7
## Halbe Größe des Zeichens im Kern eines Schlüsselknotens, als Anteil seines Radius. Beispiel: 0,5.
@export var keystone_glyph_scale: float = 0.5
## Strichbreite des Zeichens als Anteil des Radius des Schlüsselknotens. Beispiel: 0,08.
@export var keystone_glyph_width: float = 0.08
## Unter diesem Radius in Pixeln zeichnet der Schlüsselknoten kein Zeichen (zu klein zum Lesen).
## Beispiel: 9.
@export var keystone_glyph_min_radius_px: float = 9.0
## Breite der Verbindungen in Einheiten.
@export var link_width: float = 3.0
## Zoom beim Öffnen, mit dem Start in der Mitte (größer als 0); kleiner, wenn der ganze Baum sonst
## nicht ins Bild passt. Beispiel: 0,7.
@export var initial_zoom: float = 0.7
## Grenzen des Zooms (größer als 0). Beispiel: 0,3 und 2,5.
@export var min_zoom: float = 0.12
@export var max_zoom: float = 2.5
## Faktor je Mausrad-Schritt (größer als 1). Beispiel: 1,15.
@export var zoom_step: float = 1.15
## Ab so vielen Pixeln Bewegung ist ein Linksklick ein Ziehen (mindestens 0). Beispiel: 6.
@export var drag_threshold_px: float = 6.0
## Sterne im Hintergrund (mindestens 0). Beispiel: 160.
@export var star_count: int = 160

@export_group("Farben")
## Hintergrund (Navy).
@export var background_color: Color = Color("0b1220")
## Leuchten in der Mitte des Hintergrunds.
@export var background_glow_color: Color = Color(0.2, 0.3, 0.55, 0.45)
## Sterne.
@export var star_color: Color = Color(0.75, 0.82, 1.0, 0.35)
## Verbindung, nicht vergeben.
@export var link_color: Color = Color(0.58, 0.64, 0.72, 0.22)
## Verbindung zwischen zwei vergebenen Knoten (Gold).
@export var link_allocated_color: Color = Color("d9a441")
## Verbindung von einem vergebenen zu einem erreichbaren Knoten.
@export var link_reachable_color: Color = Color(0.85, 0.75, 0.5, 0.45)
## Ring eines nicht vergebenen Knotens (gedämpftes Gold).
@export var ring_color: Color = Color(0.6, 0.47, 0.22, 1.0)
## Ring eines vergebenen Knotens (helles Gold).
@export var ring_allocated_color: Color = Color("f2c14e")
## Inneres eines Knotens.
@export var node_fill_color: Color = Color("141c2b")
## Zeichen im kleinen Knoten.
@export var glyph_color: Color = Color(0.85, 0.85, 0.9, 1.0)
## Schein um vergebene Knoten.
@export var allocated_glow_color: Color = Color(1.0, 0.78, 0.3, 0.45)
## Schein um erreichbare Knoten (pulsiert).
@export var reachable_glow_color: Color = Color(0.85, 0.9, 1.0, 0.35)
## Rand eines Knotens unter dem Zeiger.
@export var hover_color: Color = Color(1.0, 1.0, 1.0, 0.9)
## Scheibe unter großen Knoten.
@export var plate_color: Color = Color(0.2, 0.18, 0.14, 0.55)
## Rand der Scheibe.
@export var plate_rim_color: Color = Color(0.45, 0.55, 0.75, 0.35)
## Kern des Starts.
@export var start_core_color: Color = Color("3b82f6")
## Zeichen im Kern eines Schlüsselknotens.
@export var keystone_glyph_color: Color = Color(1.0, 0.97, 0.9, 1.0)
## Dunkler Rand unter dem Zeichen (lesbar auf jedem Kern).
@export var keystone_glyph_shadow_color: Color = Color(0.04, 0.06, 0.1, 0.85)
## Themen der Meisterschaften, deren Cluster auf der Scheibe einen Schimmer in der Farbe des Kerns
## tragen (PRD 5.9: Element-Cluster).
@export var shimmer_theme_ids: Array[StringName] = [&"elemente"]
## So viele Umläufe je Sekunde macht der Schimmer (mit „Animationen reduzieren“ steht er).
## Beispiel: 0,12.
@export var shimmer_turns_per_s: float = 0.12
## Deckkraft des Schimmers (0 bis 1). Beispiel: 0,55.
@export var shimmer_alpha: float = 0.55
## Deckkraft eines nicht vergebenen Knotens (0 bis 1).
@export var locked_alpha: float = 0.6
## Der Weg der Weg-Vorschau (Verbindungen und Ringe der Knoten darauf).
@export var path_preview_color: Color = Color("7dd3fc")
## Schein um einen Treffer der Suche.
@export var search_hit_color: Color = Color(0.49, 0.83, 0.99, 0.7)
## Deckkraft von allem, was kein Treffer ist, solange gesucht wird (0 bis 1).
@export var search_dim_alpha: float = 0.25
## Gewinn in der Wert-Vorschau (mindestens 4,5 : 1 zum Infokasten).
@export var preview_gain_color: Color = Color("6ee7a8")
## Verlust in der Wert-Vorschau (mindestens 4,5 : 1 zum Infokasten).
@export var preview_loss_color: Color = Color("fca5a5")
## Ringlinien und Sektorgrenzen im Hintergrund.
@export var guide_line_color: Color = Color(0.55, 0.62, 0.78, 0.16)
## Deckkraft der Sektornamen am Außenrand (0 bis 1); ihre Farbe ist die des Sektors.
@export var sector_name_alpha: float = 0.75

@export_group("Orientierung")
## Schriftgröße der Sektornamen am Außenrand in Pixeln (bei Zoom 1). Beispiel: 64.
@export var sector_name_font_size: int = 64
## Kleiner wird die Schrift der Sektornamen auch weit herausgezoomt nicht, in Pixeln. Beispiel: 13.
@export var sector_name_min_font_size: int = 13
## So weit hinter den Schlüsselknoten stehen die Sektornamen, in Einheiten. Beispiel: 170.
@export var sector_name_offset: float = 170.0

@export_group("Rückmeldung")
## Funken um einen frisch vergebenen Knoten (0 = keine). Dauer und Helligkeit: `UiMotionConfig`.
@export var spark_count: int = 8
## So weit fliegen die Funken, als Vielfaches des Knotenradius. Beispiel: 2,4.
@export var spark_distance: float = 2.4
## Ein frisch vergebener Schlüsselknoten: so weit läuft seine Welle in seiner Farbe, als Vielfaches
## seines Radius (größer als 1). Beispiel: 4.
@export var keystone_flash_ring_scale: float = 4.0
## So groß wird sein Zeichen dabei, bevor es verblasst (größer als 1; mit „Blitzen verringern“ ohne
## Zeichen und Welle). Beispiel: 2,6.
@export var keystone_flash_glyph_scale: float = 2.6


## Der Radius, mit dem ein Knoten dieser Art gezeichnet wird, in Einheiten des Baums.
func get_node_radius(kind: PassiveNode.Kind) -> float:
	match kind:
		PassiveNode.Kind.START:
			return start_radius
		PassiveNode.Kind.NOTABLE:
			return notable_radius
		PassiveNode.Kind.KEYSTONE:
			return keystone_radius
		PassiveNode.Kind.WAY:
			return way_radius
		PassiveNode.Kind.SOCKET:
			return socket_radius
	return small_radius


## Wie die Art eines Knotens im Infokasten heißt.
func get_kind_text(kind: PassiveNode.Kind) -> String:
	match kind:
		PassiveNode.Kind.START:
			return kind_start_text
		PassiveNode.Kind.NOTABLE:
			return kind_notable_text
		PassiveNode.Kind.KEYSTONE:
			return kind_keystone_text
		PassiveNode.Kind.WAY:
			return kind_way_text
		PassiveNode.Kind.SOCKET:
			return kind_socket_text
	return kind_small_text


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"level_format": PackedStringArray(["level", "xp", "needed"]),
		"max_level_format": PackedStringArray(["level"]),
		"points_format": PackedStringArray(["free", "total"]),
		"character_points_format": PackedStringArray(["free", "total"]),
		"level_up_result_format": PackedStringArray(["level", "points"]),
		"dev_add_kills_format": PackedStringArray(["kills"]),
		"bonus_line_format": PackedStringArray(["stat", "value"]),
		"search_hits_format": PackedStringArray(["count"]),
		"path_points_format": PackedStringArray(["count"]),
		"path_points_missing_format": PackedStringArray(["count", "free"]),
		"preview_power_format": PackedStringArray(["value"]),
		"preview_dps_format": PackedStringArray(["value"]),
		"preview_ehp_format": PackedStringArray(["value"]),
		"socket_relic_format": PackedStringArray(["relic"]),
		"dev_toggle_text": PackedStringArray(),
		"specialization_locked_tooltip_format": PackedStringArray(["names"]),
		"specialization_chosen_format": PackedStringArray(["name"]),
		"specialization_dormant_format": PackedStringArray(["name"]),
		"specialization_notable_format": PackedStringArray(["theme"]),
		"sector_points_format": PackedStringArray(["points"]),
		"sector_points_one_format": PackedStringArray(["points"]),
		"sector_next_format": PackedStringArray(["min", "bonus"]),
		"threshold_preview_format": PackedStringArray(["zone", "min", "bonus"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	for value_name: String in [
		"start_radius",
		"small_radius",
		"notable_radius",
		"keystone_radius",
		"way_radius",
		"socket_radius",
		"link_width",
		"min_zoom",
		"max_zoom",
		"initial_zoom",
		"specialization_marker_scale",
		"keystone_glyph_scale",
		"keystone_glyph_width",
		"sector_pip_radius",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	if min_zoom > max_zoom:
		problems.append("min_zoom darf nicht größer als max_zoom sein.")
	if notable_plate_scale <= 1.0:
		problems.append("notable_plate_scale muss größer als 1 sein.")
	if zoom_step <= 1.0:
		problems.append("zoom_step muss größer als 1 sein.")
	if search_icon == null:
		problems.append("search_icon fehlt.")
	if specialization_expanded_icon == null or specialization_collapsed_icon == null:
		problems.append("specialization_expanded_icon und _collapsed_icon fehlen.")
	if dev_kill_step < 1:
		problems.append("dev_kill_step muss mindestens 1 sein.")
	if star_count < 0:
		problems.append("star_count darf nicht negativ sein.")
	problems.append_array(ConfigChecks.find_range_problems("locked_alpha", locked_alpha, 0.0, 1.0))
	for alpha_name: String in ["search_dim_alpha", "sector_name_alpha"]:
		var alpha: float = get(alpha_name)
		problems.append_array(ConfigChecks.find_range_problems(alpha_name, alpha, 0.0, 1.0))
	if sector_name_font_size < 1:
		problems.append("sector_name_font_size muss mindestens 1 sein.")
	if spark_count < 0:
		problems.append("spark_count darf nicht negativ sein.")
	problems.append_array(ConfigChecks.find_positive_problems("spark_distance", spark_distance))
	for alpha_name: String in ["sector_next_alpha", "shimmer_alpha"]:
		var alpha: float = get(alpha_name)
		problems.append_array(ConfigChecks.find_range_problems(alpha_name, alpha, 0.0, 1.0))
	for factor_name: String in [
		"large_socket_length", "keystone_flash_ring_scale", "keystone_flash_glyph_scale"
	]:
		var factor: float = get(factor_name)
		if factor < 1.0:
			problems.append("%s muss mindestens 1 sein." % factor_name)
	if specialization_bar_min_width < 200.0:
		problems.append("specialization_bar_min_width muss mindestens 200 sein.")
	if sector_counter_font_size < 1 or sector_counter_min_font_size < 1:
		problems.append("sector_counter_font_size und _min_font_size müssen mindestens 1 sein.")
	if specialization_accent_width < 0 or specialization_chosen_border_width < 0:
		problems.append(
			"specialization_accent_width und _chosen_border_width dürfen nicht negativ sein."
		)
	if shimmer_turns_per_s < 0.0 or specialization_marker_pulse_hz < 0.0:
		problems.append(
			"shimmer_turns_per_s und specialization_marker_pulse_hz dürfen nicht negativ sein."
		)
	return problems
