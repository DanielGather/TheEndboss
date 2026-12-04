class_name EmberBeamView
extends Node2D
## Die vorläufige Optik des Glutstrahls (PRD Zauber, Auslöser, Runenwörter 4.2, Etappe 2), im
## Dungeon (`DungeonSpellcaster`) und im Boss-Kampf (`PlayerSpellcaster`): eine Linie von der
## Stabspitze zum Ende des Strahls, die mit dem Aufheizen von der Grundfarbe zur Weißglut wird und
## dicker flimmert, dünnere Linien vom Ziel zu den Nebenzielen der Rune Streulicht. Farben und
## Breiten aus der `EmberBeamConfig`; die echte Optik (Shader, Funken, Licht) kommt in Etappe 5.
## Nur Anzeige: Wen der Strahl trifft, steht schon fest.

var _config: EmberBeamConfig
var _origin: Vector2 = Vector2.ZERO
## Wo die Strahlen enden: erst das Ende des Hauptstrahls, dann die Nebenziele; leer = aus.
var _ends: PackedVector2Array = PackedVector2Array()
var _heat_fraction: float = 0.0


static func create(config: EmberBeamConfig) -> EmberBeamView:
	var view := EmberBeamView.new()
	view.name = "EmberBeamView"
	view._config = config
	return view


## Zeigt den Strahl von `origin` zu `ends` (leer: aus) mit dieser Hitze (0 bis 1).
func show_beam(origin: Vector2, ends: PackedVector2Array, heat_fraction: float) -> void:
	if _ends.is_empty() and ends.is_empty():
		return
	_origin = origin
	_ends = ends
	_heat_fraction = clampf(heat_fraction, 0.0, 1.0)
	queue_redraw()


## Ist der Strahl gerade zu sehen?
func is_showing() -> bool:
	return not _ends.is_empty()


func _draw() -> void:
	if _ends.is_empty():
		return
	var color := _config.beam_color.lerp(_config.hot_beam_color, _heat_fraction)
	var width := _config.beam_width_px * (1.0 + _heat_fraction)
	draw_line(_origin, _ends[0], color, width, true)
	for index in range(1, _ends.size()):
		draw_line(_ends[0], _ends[index], color, width * _config.split_width_factor, true)
