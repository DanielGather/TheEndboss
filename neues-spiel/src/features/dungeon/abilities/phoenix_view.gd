class_name PhoenixView
extends Node2D
## Die Explosion der Phönixasche (PRD Fähigkeiten-Upgrades 8.1): ein wachsender Ring mit goldenem
## Glühen um die Figur, dazu die Zeitlupe. Die Zeitlupe läuft in echter Zeit (ein Tween, der
## `Engine.time_scale` ignoriert) und gibt das Tempo danach wieder frei; verlässt die Ansicht den
## Baum, ist das Tempo sofort wieder normal. Nur Optik: Wen die Explosion trifft, entscheidet
## `PhoenixRevive`.

var _effect: PhoenixAshEffect = null
var _age_ms: float = INF


## Spielt die Explosion an dieser Stelle und startet die Zeitlupe.
func play(center: Vector2, effect: PhoenixAshEffect) -> void:
	position = center
	_effect = effect
	_age_ms = 0.0
	queue_redraw()
	_start_slowmo(effect)


## Lässt die Explosion altern (das Delta des Spiels in Millisekunden).
func advance(delta_ms: float) -> void:
	if not is_playing():
		return
	_age_ms += delta_ms
	queue_redraw()


## Läuft die Animation noch?
func is_playing() -> bool:
	return _effect != null and _age_ms < _effect.explosion_duration_ms


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _start_slowmo(effect: PhoenixAshEffect) -> void:
	if effect.slowmo_duration_sec <= 0.0 or effect.slowmo_time_scale >= 1.0 or not is_inside_tree():
		return
	Engine.time_scale = effect.slowmo_time_scale
	var slowmo := create_tween().set_ignore_time_scale(true).set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)
	slowmo.tween_interval(effect.slowmo_duration_sec)
	slowmo.tween_callback(_end_slowmo)


func _end_slowmo() -> void:
	Engine.time_scale = 1.0


func _draw() -> void:
	if not is_playing():
		return
	var progress := _age_ms / _effect.explosion_duration_ms
	var radius := _effect.explosion_radius_px * progress
	var fade := 1.0 - progress
	draw_circle(Vector2.ZERO, radius, Color(_effect.explosion_color, 0.25 * fade))
	draw_arc(
		Vector2.ZERO,
		radius,
		0.0,
		TAU,
		48,
		Color(_effect.explosion_color, fade),
		_effect.ring_thickness_px,
		true
	)
