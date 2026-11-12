class_name GraveFieldView
extends Node2D
## Ein Grabfeld in der Szene (PRD Boss3_Seelenhirte, Abschnitt 9.2). Warnung: ein dünner
## rot-violetter Ring auf vollem Radius und eine pulsierende Füllung, die von der Mitte auf den
## vollen Radius wächst und genau am Ende der Warnung ankommt. Aktiv: ein wirbelnder Kreis (Shader
## oder Verlauf) mit hellem Rand und aufsteigenden Funken, beim Aktivwerden ein kurzer Lichtblitz,
## in den letzten `fade_out_s` blendet er aus. Die Ansicht führt nur aus: Zustand und Zeit kommen
## von der Domain (`GraveFieldAbility`); die Ansichten kommen aus einem Pool des Bosses.

var _look: GraveFieldLook = null
var _art: GraveFieldArt = null
var _zone_id: int = 0
var _was_active: bool = false
var _pulse_time_s: float = 0.0
var _warning_ring: Line2D
var _warning_fill: Polygon2D
var _active: Sprite2D
var _rim: Line2D
var _particles: GPUParticles2D


## Gibt der Ansicht, was sie braucht; vor dem Einhängen aufrufen.
func setup(look: GraveFieldLook, art: GraveFieldArt, radius: float) -> void:
	_look = look
	_art = art
	_warning_fill = Polygon2D.new()
	_warning_fill.polygon = art.circle
	add_child(_warning_fill)
	_warning_ring = _ring(look.warning_color, look.warning_ring_width)
	_active = Sprite2D.new()
	_active.texture = art.active_texture
	_active.material = art.active_material
	_active.scale = Vector2.ONE * radius * 2.0 / GraveFieldArt.TEXTURE_SIZE_PX
	add_child(_active)
	_rim = _ring(look.rim_line_color, look.rim_line_width)
	_particles = GPUParticles2D.new()
	_particles.amount = maxi(look.particle_amount, 1)
	_particles.lifetime = look.particle_lifetime_s
	_particles.process_material = art.particle_material
	_particles.texture = art.particle_texture
	_particles.material = art.additive_material
	add_child(_particles)
	release()


func _process(delta: float) -> void:
	_pulse_time_s += delta
	var pulse := 0.5 + 0.5 * sin(TAU * _look.warning_pulse_hz * _pulse_time_s)
	_warning_fill.color = Color(
		_look.warning_color.lerp(_look.warning_dark_color, pulse), _look.fill_alpha
	)


## Zeigt die Zone der Domain: Warnung mit wachsender Füllung (`warning_progress` 0 bis 1) oder
## aktiv.
func show_zone(zone: HazardZone, warning_progress: float) -> void:
	_zone_id = zone.id
	position = zone.position
	visible = true
	set_process(true)
	var is_active := zone.state == HazardZone.State.ACTIVE
	_warning_ring.visible = not is_active
	_warning_fill.visible = not is_active
	_warning_fill.scale = Vector2.ONE * warning_progress
	_active.visible = is_active
	_rim.visible = is_active
	_particles.emitting = is_active and _look.particle_amount > 0
	if is_active and not _was_active:
		_flash()
	_was_active = is_active
	var fade_ms := _look.fade_out_s * 1000.0
	var alpha := 1.0
	if is_active and fade_ms > 0.0 and zone.remaining_ms < fade_ms:
		alpha = zone.remaining_ms / fade_ms
	modulate.a = alpha


## Die Zone ist weg: Die Ansicht versteckt sich und geht zurück in den Pool.
func release() -> void:
	_zone_id = 0
	_was_active = false
	visible = false
	_particles.emitting = false
	set_process(false)


## Die Nummer der Zone, 0 im Pool.
func get_zone_id() -> int:
	return _zone_id


func _ring(color: Color, width: float) -> Line2D:
	var ring := Line2D.new()
	ring.points = _art.circle
	ring.closed = true
	ring.width = width
	ring.default_color = color
	add_child(ring)
	return ring


## Kurzer Lichtblitz beim Aktivwerden: größer und zurück.
func _flash() -> void:
	if not is_inside_tree():
		return
	var half_s := _look.flash_ms / 2000.0
	var flash := create_tween()
	flash.tween_property(self, "scale", Vector2.ONE * _look.flash_scale, half_s)
	flash.tween_property(self, "scale", Vector2.ONE, half_s)
