class_name CastFizzle
extends Node2D
## Das Zeichen eines ausgefallenen Wurfs (Zusatzbonus Instabil, PRD Barriere/Schwarzglut/Verderben
## 6.4, Etappe 9): An der Stabspitze verpufft ein kleiner Rauchring mit Funken, dazu ein leiser Ton.
## Ohne Zufall (die Funken liegen gleichmäßig), damit es keinen Wurf verschiebt. Es entfernt sich
## nach `RuneCorruptionUiConfig.fizzle_duration_s` selbst. Mit „Animationen reduzieren“ steht der
## Ring kurz still und verblasst.

const UI_CONFIG: RuneCorruptionUiConfig = preload(
	"res://src/config/runes/corruption/rune_corruption_ui_config.tres"
)

var _elapsed_s: float = 0.0


## Lässt an dieser Stelle (`position` in `parent`) einen Wurf verpuffen.
static func spawn(parent: Node, at: Vector2) -> CastFizzle:
	var fizzle := CastFizzle.new()
	fizzle.position = at
	fizzle.z_index = 5
	parent.add_child(fizzle)
	AudioService.play(SoundEvent.Id.CAST_FIZZLED)
	return fizzle


## Wie weit das Verpuffen ist (0 bis 1).
func get_progress() -> float:
	return clampf(_elapsed_s / UI_CONFIG.fizzle_duration_s, 0.0, 1.0)


func _process(delta: float) -> void:
	_elapsed_s += delta
	if _elapsed_s >= UI_CONFIG.fizzle_duration_s:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progress := get_progress()
	var spread := 1.0 if InterfaceService.is_motion_reduced() else ease(progress, 0.4)
	var radius := UI_CONFIG.fizzle_radius_px * (0.35 + 0.65 * spread)
	var color := UI_CONFIG.fizzle_color
	color.a *= 1.0 - progress
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, color, maxf(1.5, radius * 0.18), true)
	var smoke := color
	smoke.a *= 0.35
	draw_circle(Vector2.ZERO, radius * 0.7, smoke)
	var count := UI_CONFIG.fizzle_spark_count
	for spark_index in count:
		var angle := TAU * spark_index / count + 0.4
		var direction := Vector2.from_angle(angle)
		var start := direction * radius * 0.8
		draw_line(start, start + direction * radius * 0.45, color, 1.5, true)
