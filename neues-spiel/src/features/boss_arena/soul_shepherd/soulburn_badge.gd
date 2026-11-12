class_name SoulburnBadge
extends Node2D
## Seelenbrand an der Spielfigur (PRD Boss3_Seelenhirte, Abschnitt 9.9): ein violetter,
## pulsierender Schimmer um die Figur, kleine aufsteigende Funken und an ihrer Lebensleiste ein
## Symbol (Kreis mit äußerem Ring), in dessen Mitte die verbleibenden Sekunden herunterzählen
## (`StatusBadge`). Der Boss zeichnet das selbst an der Position der Figur, damit die Arena keinen
## Boss beim Namen kennt; den Körper der Figur färbt es deshalb nicht ein, es liegt darüber.

var _look: StatusLook = null
var _pulse_s: float = 0.0
var _text: String = ""
var _sparks: GPUParticles2D


func setup(look: StatusLook, art: SoulArt) -> void:
	_look = look
	_sparks = SoulArt.sparks(
		art,
		look.soulburn_spark_amount,
		look.soulburn_spark_lifetime_s,
		look.soulburn_spark_size,
		look.soulburn_color
	)
	var process := _sparks.process_material as ParticleProcessMaterial
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = look.soulburn_glow_radius
	process.direction = Vector3(0.0, -1.0, 0.0)
	process.spread = 0.0
	process.initial_velocity_min = look.soulburn_spark_speed
	process.initial_velocity_max = look.soulburn_spark_speed
	add_child(_sparks)
	visible = false
	_sparks.emitting = false


func _process(delta: float) -> void:
	_pulse_s += delta
	queue_redraw()


## Zeigt Seelenbrand an der Figur mit der Restzeit (aufgerundete Sekunden); ohne Restzeit
## verschwindet alles.
func show_burn(player_position: Vector2, remaining_ms: float) -> void:
	position = player_position
	var is_burning := remaining_ms > 0.0
	if is_burning != visible:
		_sparks.emitting = is_burning and _look.soulburn_spark_amount > 0
	visible = is_burning
	set_process(is_burning)
	_text = _look.soulburn_badge_format % ceili(remaining_ms / 1000.0)


## Der Text der Restzeit.
func get_text() -> String:
	return _text


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(TAU * _look.soulburn_pulse_hz * _pulse_s)
	var glow := Color(_look.soulburn_color, _look.soulburn_glow_alpha * pulse)
	draw_circle(Vector2.ZERO, _look.soulburn_glow_radius, glow)
	StatusBadge.draw(
		self,
		_look,
		_look.soulburn_badge_offset,
		_look.soulburn_badge_radius,
		_look.soulburn_color,
		_look.soulburn_badge_ring_color,
		_text
	)
