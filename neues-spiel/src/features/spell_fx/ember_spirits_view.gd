class_name EmberSpiritsView
extends Node2D
## Die vorläufige Optik der Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3, Etappe 3), im
## Dungeon (`DungeonSpellcaster`) und im Boss-Kampf (`PlayerSpellcaster`): kleine Glutkugeln, die
## um die Figur kreisen (erloschene fehlen), eine kurze Spur von der Figur zu jedem Stoß und ein
## Ring, wo ein Geist mit Opferglut explodiert. Farben und Maße aus der `EmberSpiritsConfig`; die
## echte Optik (Flammengestalten, Anlauf, Aufstieben, Neubildung aus Funken) kommt in Etappe 5. Nur
## Anzeige: Wen die Geister treffen, steht schon fest.

var _config: EmberSpiritsConfig
var _center: Vector2 = Vector2.ZERO
var _spirit_points: PackedVector2Array = PackedVector2Array()
## Spuren und Explosionen, die noch zu sehen sind: Endpunkt und Restzeit in Millisekunden.
var _trails: Array[Fading] = []
var _bursts: Array[Fading] = []


## Etwas, das kurz zu sehen ist und verblasst.
class Fading:
	extends RefCounted
	var point: Vector2
	var remaining_ms: float


static func create(config: EmberSpiritsConfig) -> EmberSpiritsView:
	var view := EmberSpiritsView.new()
	view.name = "EmberSpiritsView"
	view._config = config
	return view


## Zeigt die Geister um `center` (die Mitte der Figur) nach diesem Bild (`delta_ms`): die lebenden
## aus `pack`, neue Stöße zu `strikes` und Explosionen bei `bursts`.
func show_spirits(
	delta_ms: float,
	center: Vector2,
	pack: EmberSpiritPack,
	strikes: PackedVector2Array,
	bursts: PackedVector2Array
) -> void:
	_center = center
	_spirit_points = PackedVector2Array()
	var count := pack.get_count()
	var turn := pack.get_elapsed_ms() / 1000.0 * _config.orbit_turns_per_s * TAU
	for index in count:
		if not pack.is_alive(index):
			continue
		var angle := turn + TAU * index / count
		_spirit_points.append(center + Vector2.from_angle(angle) * _config.orbit_radius_px)
	_trails = _fade(_trails, delta_ms, strikes)
	_bursts = _fade(_bursts, delta_ms, bursts)
	queue_redraw()


## Wie viele Geister gerade zu sehen sind.
func get_visible_spirit_count() -> int:
	return _spirit_points.size()


func _fade(
	fadings: Array[Fading], delta_ms: float, new_points: PackedVector2Array
) -> Array[Fading]:
	var kept: Array[Fading] = []
	for fading in fadings:
		fading.remaining_ms -= delta_ms
		if fading.remaining_ms > 0.0:
			kept.append(fading)
	for point in new_points:
		var fading := Fading.new()
		fading.point = point
		fading.remaining_ms = _config.trail_ms
		kept.append(fading)
	return kept


func _draw() -> void:
	var color := _config.spirit_color
	for trail in _trails:
		var alpha := trail.remaining_ms / _config.trail_ms
		draw_line(_center, trail.point, Color(color, color.a * alpha), 2.0, true)
	for burst in _bursts:
		var share := burst.remaining_ms / _config.trail_ms
		var burst_color := Color(_config.burst_color, _config.burst_color.a * share)
		draw_arc(
			burst.point, _config.orbit_radius_px * (2.0 - share), 0.0, TAU, 32, burst_color, 3.0
		)
	for point in _spirit_points:
		draw_circle(point, _config.spirit_radius_px, color)
		draw_circle(point, _config.spirit_radius_px * 0.5, color.lightened(0.5))
