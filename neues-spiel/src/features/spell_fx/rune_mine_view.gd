class_name RuneMineView
extends Node2D
## Die vorläufige Optik der Runenmine (PRD Zauber, Auslöser, Runenwörter 4.4, Etappe 4), im Dungeon
## (`DungeonSpellcaster`) und im Boss-Kampf (`PlayerSpellcaster`): ein Runenzeichen je liegender
## Mine (blass, bis sie scharf ist, dann kräftig mit Ring) und ein kurzer, wachsender Ring je
## Explosion. Farben und Maße aus der `RuneMineConfig`; die echte Optik (Runenzeichen, das beim
## Scharfwerden einrastet, Aufblitzen, Bodenriss) kommt in Etappe 5. Nur Anzeige: Wen die Mine
## trifft, steht schon fest.

var _config: RuneMineConfig
## Die liegenden Minen dieses Bildes: Ort und ob sie scharf sind.
var _mine_points: PackedVector2Array = PackedVector2Array()
var _armed: Array[bool] = []
## Explosionen, die noch zu sehen sind.
var _blasts: Array[Blast] = []


## Eine Explosion, die kurz zu sehen ist und verblasst.
class Blast:
	extends RefCounted
	var center: Vector2
	var radius: float
	var remaining_ms: float


static func create(config: RuneMineConfig) -> RuneMineView:
	var view := RuneMineView.new()
	view.name = "RuneMineView"
	view._config = config
	return view


## Zeigt die Minen `mines` nach diesem Bild (`delta_ms`) und neue Explosionen `explosions`.
func show_mines(delta_ms: float, mines: Array[RuneMine], explosions: Array[AreaPulse]) -> void:
	_mine_points = PackedVector2Array()
	_armed.clear()
	for mine in mines:
		_mine_points.append(mine.position)
		_armed.append(mine.is_armed(_config.arm_ms))
	var kept: Array[Blast] = []
	for blast in _blasts:
		blast.remaining_ms -= delta_ms
		if blast.remaining_ms > 0.0:
			kept.append(blast)
	for explosion in explosions:
		var blast := Blast.new()
		blast.center = explosion.center
		blast.radius = explosion.radius
		blast.remaining_ms = _config.explosion_ms
		kept.append(blast)
	_blasts = kept
	queue_redraw()


## Wie viele Minen gerade zu sehen sind.
func get_visible_mine_count() -> int:
	return _mine_points.size()


func _draw() -> void:
	var radius := _config.mine_radius_px
	for index in _mine_points.size():
		var point := _mine_points[index]
		var color := _config.armed_color if _armed[index] else _config.unarmed_color
		draw_circle(point, radius * 0.45, color)
		draw_arc(point, radius, 0.0, TAU, 24, color, 2.0, true)
		if _armed[index]:
			draw_line(point + Vector2(-radius, 0.0), point + Vector2(radius, 0.0), color, 1.5)
			draw_line(point + Vector2(0.0, -radius), point + Vector2(0.0, radius), color, 1.5)
	for blast in _blasts:
		var share := blast.remaining_ms / _config.explosion_ms
		var color := Color(_config.explosion_color, _config.explosion_color.a * share)
		draw_circle(blast.center, blast.radius * (1.0 - share * 0.4), Color(color, color.a * 0.25))
		draw_arc(blast.center, blast.radius * (1.0 - share * 0.4), 0.0, TAU, 40, color, 3.0, true)
