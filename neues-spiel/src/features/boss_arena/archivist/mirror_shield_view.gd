class_name MirrorShieldView
extends Node2D
## Zeigt das Spiegelschild (PRD Boss4_Archivar, Abschnitt 9): ein blau-weißes Sechseck um den Boss
## mit wanderndem Glanzpunkt und die Linie eines zurückgeworfenen Feuerballs zur Figur.

var _config: ArchivistMirrorVisualConfig = null
var _strength: float = 0.0
var _is_active: bool = false
var _center: Vector2 = Vector2.ZERO
var _player_center: Vector2 = Vector2.ZERO
var _elapsed_ms: float = 0.0
var _reflect_remaining_ms: float = 0.0


func setup(config: ArchivistMirrorVisualConfig) -> void:
	_config = config


## Ein Frame: Stand des Schilds um `boss_position` und ob gerade ein Feuerball zurückflog.
func show_mirror(
	mirror: MirrorShield,
	boss_position: Vector2,
	player_center: Vector2,
	delta_ms: float,
	has_reflected: bool
) -> void:
	_strength = mirror.get_strength()
	_is_active = mirror.is_active()
	_center = boss_position + _config.center_offset
	_player_center = player_center
	_elapsed_ms += delta_ms
	_reflect_remaining_ms = maxf(0.0, _reflect_remaining_ms - delta_ms)
	if has_reflected:
		_reflect_remaining_ms = _config.reflect_ms
	queue_redraw()


## Ist gerade die Linie eines Rückwurfs zu sehen?
func is_reflect_shown() -> bool:
	return _reflect_remaining_ms > 0.0


func _draw() -> void:
	if is_reflect_shown():
		var line_color := _config.line_color
		line_color.a *= _reflect_remaining_ms / _config.reflect_ms
		draw_line(_center, _player_center, line_color, _config.reflect_width)
	if _strength <= 0.0:
		return
	var corners := PackedVector2Array()
	for corner in 7:
		corners.append(_center + Vector2.UP.rotated(TAU * corner / 6.0) * _config.radius)
	# Die Ansage baut die Kontur auf, erst das stehende Schild ist gefüllt.
	if _is_active:
		draw_colored_polygon(corners.slice(0, 6), _config.fill_color)
	for side in 6:
		var built := clampf(_strength * 6.0 - side, 0.0, 1.0)
		if built > 0.0:
			draw_line(
				corners[side],
				corners[side].lerp(corners[side + 1], built),
				_config.line_color,
				_config.line_width
			)
	if not _is_active:
		return
	var turn := fposmod(_elapsed_ms / 1000.0 * _config.glint_turns_per_s, 1.0) * 6.0
	var glint := corners[floori(turn)].lerp(corners[floori(turn) + 1], turn - floorf(turn))
	draw_circle(glint, _config.glint_radius, _config.line_color)
