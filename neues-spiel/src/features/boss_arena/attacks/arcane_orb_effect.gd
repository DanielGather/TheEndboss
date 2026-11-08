class_name ArcaneOrbEffect
extends Node2D
## Ein kurzer Effekt der Arkankugel (PRD Warlock-Mechaniken, Abschnitt 2): der Einschlag (ein Ring
## wächst und verblasst, dazu ein Stoß Funken) und der Blitz beim Abschuss (ein Lichtkreis blitzt
## auf). Er spielt einmal und gibt sich danach frei. Nur Optik, ohne Einfluss auf Treffer; Farben,
## Größen und Dauer kommen aus der `WarlockArcaneOrbConfig` (Regel 8).

## Wie fein der Ring gezeichnet wird (Zahl der Ecken; reine Zeichen-Auflösung).
const RING_POINTS: int = 32
## Breite der Linie des Rings in Pixeln.
const RING_WIDTH_PX: float = 3.0

var _ring_radius_px: float = 0.0
var _ring_color: Color = Color.TRANSPARENT

@onready var _sparks: GPUParticles2D = %Sparks
@onready var _flash: Sprite2D = %Flash


func _draw() -> void:
	if _ring_color.a <= 0.0 or _ring_radius_px <= 0.0:
		return
	draw_arc(Vector2.ZERO, _ring_radius_px, 0.0, TAU, RING_POINTS, _ring_color, RING_WIDTH_PX)


## Spielt den Einschlag an diesem Ort: Ring und Funken in den Farben der Kugel.
func play_impact(config: WarlockArcaneOrbConfig, art: ArcaneOrbArt) -> void:
	_flash.visible = false
	var duration_s := config.impact_ms / 1000.0
	var start_radius := config.hitbox_radius_px
	var end_radius := config.hitbox_radius_px * config.impact_ring_radius_factor
	_setup_sparks(config, art, duration_s)
	var growing := create_tween().set_parallel(true)
	growing.tween_method(
		func(progress: float) -> void: _show_ring(config, start_radius, end_radius, progress),
		0.0,
		1.0,
		duration_s
	)
	growing.chain().tween_callback(queue_free)


## Spielt den Blitz beim Abschuss an diesem Ort: ein Lichtkreis, der aufblitzt und verblasst.
func play_muzzle_flash(config: WarlockArcaneOrbConfig, art: ArcaneOrbArt) -> void:
	_sparks.emitting = false
	_flash.texture = art.glow_texture
	_flash.material = art.additive_material
	var full_scale := config.muzzle_flash_radius_px * 2.0 / ArcaneOrbArt.GLOW_TEXTURE_SIZE_PX
	_flash.scale = Vector2.ONE * full_scale
	var fading := create_tween().set_parallel(true)
	fading.tween_property(_flash, "modulate:a", 0.0, config.muzzle_flash_ms / 1000.0).from(1.0)
	fading.tween_property(
		_flash, "scale", Vector2.ONE * full_scale * 0.5, config.muzzle_flash_ms / 1000.0
	)
	fading.chain().tween_callback(queue_free)


func _show_ring(config: WarlockArcaneOrbConfig, from: float, to: float, progress: float) -> void:
	_ring_radius_px = lerpf(from, to, progress)
	_ring_color = Color(config.color_mid, 1.0 - progress)
	queue_redraw()


func _setup_sparks(config: WarlockArcaneOrbConfig, art: ArcaneOrbArt, duration_s: float) -> void:
	_sparks.amount = maxi(config.impact_particle_amount, 1)
	_sparks.emitting = config.impact_particle_amount > 0
	_sparks.lifetime = maxf(duration_s, 0.01)
	_sparks.one_shot = true
	_sparks.explosiveness = 1.0
	_sparks.texture = art.glow_texture
	_sparks.material = art.additive_material
	var spark_material := ParticleProcessMaterial.new()
	spark_material.gravity = Vector3.ZERO
	spark_material.direction = Vector3(1.0, 0.0, 0.0)
	spark_material.spread = 180.0
	spark_material.initial_velocity_min = config.hitbox_radius_px * config.impact_ring_radius_factor
	spark_material.initial_velocity_max = (
		config.hitbox_radius_px * config.impact_ring_radius_factor * 2.0
	)
	var spark_scale := config.hitbox_radius_px * 0.5 / ArcaneOrbArt.GLOW_TEXTURE_SIZE_PX
	spark_material.scale_min = spark_scale
	spark_material.scale_max = spark_scale * 2.0
	var color_ramp := GradientTexture1D.new()
	color_ramp.gradient = art.trail_gradient
	spark_material.color_ramp = color_ramp
	_sparks.process_material = spark_material
