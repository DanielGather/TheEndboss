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
## Bedienung unter dem Baum.
@export var hint_text: String = (
	"Linksklick: Punkt vergeben · Rechtsklick: zurücknehmen · Ziehen: verschieben"
	+ " · Mausrad: Zoom"
)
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

@export_group("Dev-Werkzeuge")
## So viele Kills schreibt der Dev-Knopf gut (nur im Debug-Build; mindestens 1). Beispiel: 100.
@export var dev_kill_step: int = 100
## Beschriftung des Dev-Knopfs; Platzhalter `{kills}`.
@export var dev_add_kills_format: String = "Dev: +{kills} Kills"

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
## Deckkraft eines nicht vergebenen Knotens (0 bis 1).
@export var locked_alpha: float = 0.6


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
		"level_up_result_format": PackedStringArray(["level", "points"]),
		"dev_add_kills_format": PackedStringArray(["kills"]),
		"bonus_line_format": PackedStringArray(["stat", "value"]),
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
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	if min_zoom > max_zoom:
		problems.append("min_zoom darf nicht größer als max_zoom sein.")
	if notable_plate_scale <= 1.0:
		problems.append("notable_plate_scale muss größer als 1 sein.")
	if zoom_step <= 1.0:
		problems.append("zoom_step muss größer als 1 sein.")
	if dev_kill_step < 1:
		problems.append("dev_kill_step muss mindestens 1 sein.")
	if star_count < 0:
		problems.append("star_count darf nicht negativ sein.")
	problems.append_array(ConfigChecks.find_range_problems("locked_alpha", locked_alpha, 0.0, 1.0))
	return problems
