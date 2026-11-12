class_name SoulPortalView
extends Node2D
## Das Portal einer Opferseele (PRD Boss3_Seelenhirte, Abschnitt 9.3): zwei gegenläufig drehende,
## additive Ringe, die von `start_radius` auf `end_radius` wachsen, eine dunkle Scheibe und Funken,
## die nach innen gesogen werden. Taucht die Seele auf, ziehen sich die Ringe in `emerge_ms`
## zusammen und verblassen, dazu ein Funkenstoß; danach geht die Ansicht zurück in den Pool. Die
## Ansicht führt nur aus, den Fortschritt gibt die Domain.

var _look: SoulPortalLook = null
var _soul_id: int = 0
var _spin_s: float = 0.0
var _closing: Tween = null
var _disc: Polygon2D
var _ring_forward: Line2D
var _ring_backward: Line2D
var _suction: GPUParticles2D
var _burst: GPUParticles2D


func setup(look: SoulPortalLook, art: SoulArt) -> void:
	_look = look
	_disc = Polygon2D.new()
	_disc.color = Color(look.disc_color, look.disc_alpha)
	add_child(_disc)
	_ring_forward = _ring(art)
	_ring_backward = _ring(art)
	_suction = SoulArt.sparks(
		art, look.suction_amount, look.suction_lifetime_s, look.spark_size, look.ring_color
	)
	var suction_process := _suction.process_material as ParticleProcessMaterial
	suction_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	suction_process.emission_ring_radius = look.end_radius
	suction_process.emission_ring_inner_radius = look.end_radius
	suction_process.emission_ring_height = 0.0
	suction_process.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
	suction_process.radial_velocity_min = -look.end_radius / look.suction_lifetime_s
	suction_process.radial_velocity_max = -look.end_radius / look.suction_lifetime_s
	add_child(_suction)
	_burst = SoulArt.sparks(
		art, look.emerge_burst_amount, look.emerge_ms / 1000.0, look.spark_size, look.ring_color
	)
	_burst.one_shot = true
	_burst.emitting = false
	var burst_process := _burst.process_material as ParticleProcessMaterial
	burst_process.spread = 180.0
	burst_process.initial_velocity_min = look.emerge_burst_speed
	burst_process.initial_velocity_max = look.emerge_burst_speed
	add_child(_burst)
	release()


func _process(delta: float) -> void:
	_spin_s += delta
	_ring_forward.rotation = TAU * _look.ring_spin_hz * _spin_s
	_ring_backward.rotation = -TAU * _look.ring_spin_hz * _spin_s


## Zeigt das Portal dieser Seele mit dem Fortschritt (0 beim Öffnen, 1 beim Auftauchen).
func show_portal(soul: SacrificeSoul, progress: float) -> void:
	_soul_id = soul.id
	position = soul.position
	visible = true
	set_process(true)
	_suction.emitting = _look.suction_amount > 0
	var radius := lerpf(_look.start_radius, _look.end_radius, clampf(progress, 0.0, 1.0))
	var arc := SoulArt.circle_points(radius, _look.circle_points, _look.ring_arc_ratio)
	_ring_forward.points = arc
	_ring_backward.points = arc
	_disc.polygon = SoulArt.circle_points(radius, _look.circle_points)


## Die Seele taucht auf: Ringe ziehen sich zusammen und verblassen, Funkenstoß; danach ist die
## Ansicht frei (`is_free`).
func close() -> void:
	if _closing != null or not visible:
		return
	_suction.emitting = false
	_burst.restart()
	if not is_inside_tree():
		release()
		return
	_closing = create_tween().set_parallel()
	_closing.tween_property(self, "scale", Vector2.ZERO, _look.emerge_ms / 1000.0)
	_closing.tween_property(self, "modulate:a", 0.0, _look.emerge_ms / 1000.0)
	_closing.chain().tween_callback(release)


## Zurück in den Pool.
func release() -> void:
	if _closing != null:
		_closing.kill()
		_closing = null
	_soul_id = 0
	visible = false
	scale = Vector2.ONE
	modulate.a = 1.0
	_suction.emitting = false
	set_process(false)


## Die Nummer der Seele, 0 im Pool.
func get_soul_id() -> int:
	return _soul_id


## Ist die Ansicht frei (nicht sichtbar und nicht am Schließen)?
func is_free() -> bool:
	return not visible and _closing == null


func _ring(art: SoulArt) -> Line2D:
	var ring := Line2D.new()
	ring.width = _look.ring_width
	ring.default_color = _look.ring_color
	ring.material = art.additive_material
	add_child(ring)
	return ring
