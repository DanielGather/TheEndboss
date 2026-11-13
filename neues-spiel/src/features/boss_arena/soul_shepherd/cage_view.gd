class_name CageView
extends Node2D
## Das Knochengefängnis (PRD Boss3_Seelenhirte, Abschnitt 9.6). Die Ansage ist ein Ring aus
## Zacken, der sich über der Figur von `announce_start_radius` auf den Radius des Käfigs schließt.
## Der Käfig hat Knochenzacken im Kreis, die aus dem Boden wachsen, einen dünnen Verbindungsring und
## eine eigene Leiste. Ein Treffer von innen lässt die getroffene Seite weiß blitzen, mit
## Splittern. Der Zünder ist ein rot-violetter Ring, der in genau `fuse_s` vom Sprengradius auf 0
## schrumpft; darunter wird eine Füllfläche dichter, und in der letzten Sekunde blinkt er.
##
## Der Einschlag zeigt Lichtsäule, Ring, Funken und Kamerawackeln. Ein zerstörter Käfig zerspringt
## nach außen, ein verlassener fällt in sich zusammen; der Zünder läuft bis zum Einschlag weiter.
## Die Ansicht sitzt im Ursprung der Arena und führt nur aus; sie hält immer nur ein Gefängnis.

## Kamerawackeln (Einschlag); der Boss reicht es an die Arena weiter.
signal shake_requested(shake_px: float, shake_ms: float)

var _look: CageLook = null
var _config: BoneCageConfig = null
var _art: SoulArt = null
var _cage_id: int = 0
var _cage_center: Vector2 = Vector2.ZERO
var _is_closed: bool = false
var _time_s: float = 0.0
var _fuse_radius: float = 0.0
var _fuse_fill: Polygon2D
var _fuse_ring: Line2D
var _announce: Node2D
var _cage_root: Node2D
var _spikes: Array[Polygon2D] = []
var _ring: Line2D
var _health_bar: EntityHealthBar


func setup(
	look: CageLook, config: BoneCageConfig, art: SoulArt, health_bar_scene: PackedScene
) -> void:
	_look = look
	_config = config
	_art = art
	_fuse_fill = Polygon2D.new()
	_fuse_fill.polygon = SoulArt.circle_points(1.0, look.circle_points)
	_fuse_fill.color = look.fuse_fill_color
	add_child(_fuse_fill)
	_fuse_ring = Line2D.new()
	_fuse_ring.closed = true
	_fuse_ring.width = look.fuse_ring_width
	_fuse_ring.default_color = look.fuse_ring_color
	add_child(_fuse_ring)
	_announce = Node2D.new()
	add_child(_announce)
	for index in look.announce_spike_count:
		var spike := _spike(look.announce_spike_size, look.announce_color)
		_announce.add_child(spike)
	_cage_root = Node2D.new()
	add_child(_cage_root)
	_ring = Line2D.new()
	_ring.closed = true
	_ring.width = look.ring_width
	_ring.default_color = look.ring_color
	_ring.points = SoulArt.circle_points(config.radius, look.circle_points)
	_cage_root.add_child(_ring)
	for index in look.spike_count:
		var angle := TAU * index / look.spike_count
		var spike := _spike(look.spike_size, look.bone_color, look.bone_outline_color)
		spike.position = Vector2(cos(angle), sin(angle)) * config.radius
		_cage_root.add_child(spike)
		_spikes.append(spike)
	_health_bar = health_bar_scene.instantiate() as EntityHealthBar
	_cage_root.add_child(_health_bar)
	_health_bar.setup(look.health_bar)
	_hide_all()


func _process(delta: float) -> void:
	_time_s += delta
	var blinking := _fuse_ring.visible and _fuse_radius <= _blink_radius()
	var blink_off := blinking and fmod(_time_s * _look.fuse_blink_hz, 1.0) >= 0.5
	_fuse_ring.modulate.a = 0.0 if blink_off else 1.0


## Hält die Ansicht dem Gefängnis der Domain nach: Ansage, Käfig, Zünder, Ende und Einschläge.
func sync(ability: BoneCageAbility) -> void:
	var cage := ability.get_cage()
	if ability.consume_broken():
		_play_broken()
	if ability.consume_escaped():
		_play_escaped()
	for blast_center in ability.consume_blasts():
		AudioService.play(SoundEvent.Id.CAGE_BLAST)
		_play_blast(blast_center)
	if cage == null:
		_hide_all()
		return
	set_process(true)
	if cage.id != _cage_id:
		_cage_id = cage.id
		_is_closed = false
	_cage_center = cage.center
	match cage.state:
		BoneCage.State.CASTING:
			_show_announcement(cage)
		BoneCage.State.CLOSED:
			_show_closed(cage)
		BoneCage.State.FUSE:
			_announce.visible = false
			_health_bar.visible = false
	if cage.state != BoneCage.State.CASTING:
		_show_fuse(cage)


## Ein Feuerball hat die Wand an dieser Stelle getroffen: Die Zacken dieser Seite blitzen weiß,
## Knochensplitter fliegen.
func flash_at(hit_position: Vector2) -> void:
	if not _is_closed or not _cage_root.visible:
		return
	var hit_angle := (hit_position - _cage_center).angle()
	var half_span := deg_to_rad(_look.hit_flash_span_deg) / 2.0
	var brightness := _look.hit_flash_brightness
	for spike in _spikes:
		if absf(angle_difference(spike.position.angle(), hit_angle)) > half_span:
			continue
		spike.modulate = Color(brightness, brightness, brightness)
		if is_inside_tree():
			var fade := spike.create_tween()
			fade.tween_property(spike, "modulate", Color.WHITE, _look.hit_flash_ms / 1000.0)
		else:
			spike.modulate = Color.WHITE
	var splinters := _burst(
		_look.splinter_amount, _look.splinter_s, _look.splinter_size, _look.splinter_speed
	)
	splinters.position = hit_position
	add_child(splinters)


## Der Radius des Zünder-Rings in diesem Augenblick (0 genau beim Einschlag).
func get_fuse_ring_radius() -> float:
	return _fuse_radius


## Ist der Käfig zu sehen (Zacken, Ring, Leiste)?
func is_cage_visible() -> bool:
	return _cage_root.visible


## Ist die Ansage zu sehen?
func is_announcing() -> bool:
	return _announce.visible


## Alles weg (kein Gefängnis, Seelenernte, Tod des Bosses); laufende Effekte enden von selbst.
func clear() -> void:
	_hide_all()


func _show_announcement(cage: BoneCage) -> void:
	var cast_ms := _config.cast_s * 1000.0
	var progress := clampf(1.0 - cage.cast_remaining_ms / cast_ms, 0.0, 1.0)
	var radius := lerpf(_look.announce_start_radius, _config.radius, progress)
	_announce.visible = true
	_announce.position = cage.center
	var spikes := _announce.get_children()
	for index in spikes.size():
		var angle := TAU * index / spikes.size()
		var spike := spikes[index] as Node2D
		spike.position = Vector2(cos(angle), sin(angle)) * radius
		# Die Spitze zeigt zur Mitte.
		spike.rotation = angle - PI / 2.0
	_cage_root.visible = false
	_fuse_ring.visible = false
	_fuse_fill.visible = false


func _show_closed(cage: BoneCage) -> void:
	_announce.visible = false
	_cage_root.position = cage.center
	_health_bar.visible = true
	_health_bar.show_health(cage.hp, cage.max_hp)
	if _is_closed:
		return
	_is_closed = true
	_cage_root.visible = true
	_cage_root.scale = Vector2(1.0, 0.0)
	if not is_inside_tree():
		_cage_root.scale = Vector2.ONE
		return
	var grow := _cage_root.create_tween()
	grow.tween_property(_cage_root, "scale", Vector2.ONE, _look.grow_ms / 1000.0)


## Der Zünder: Der Ring schrumpft in genau `fuse_s` vom Sprengradius auf 0, die Füllfläche wird
## dichter.
func _show_fuse(cage: BoneCage) -> void:
	var fuse_ms := _config.fuse_s * 1000.0
	var remaining := clampf(cage.fuse_remaining_ms / fuse_ms, 0.0, 1.0)
	_fuse_radius = _config.blast_radius * remaining
	_fuse_ring.visible = true
	_fuse_ring.position = cage.center
	_fuse_ring.points = SoulArt.circle_points(maxf(_fuse_radius, 0.01), _look.circle_points)
	_fuse_fill.visible = true
	_fuse_fill.position = cage.center
	_fuse_fill.scale = Vector2.ONE * _config.blast_radius
	_fuse_fill.color.a = _look.fuse_fill_max_alpha * (1.0 - remaining)


func _blink_radius() -> float:
	return _config.blast_radius * _look.fuse_blink_last_s / _config.fuse_s


## Zerstört: Die Zacken zerspringen nach außen, der Käfig ist sofort weg.
func _play_broken() -> void:
	_cage_root.visible = false
	var shards := _burst(_look.break_amount, _look.break_s, _look.splinter_size, _look.break_speed)
	shards.position = _cage_center
	var process := shards.process_material as ParticleProcessMaterial
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_radius = _config.radius
	process.emission_ring_inner_radius = _config.radius
	process.emission_ring_height = 0.0
	process.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
	add_child(shards)


## Herausgeblinkt: Der Käfig fällt in sich zusammen.
func _play_escaped() -> void:
	_health_bar.visible = false
	if not is_inside_tree():
		_cage_root.visible = false
		return
	var collapse := _cage_root.create_tween()
	collapse.tween_property(_cage_root, "scale", Vector2(1.0, 0.0), _look.collapse_ms / 1000.0)
	collapse.tween_callback(func() -> void: _cage_root.visible = false)


## Der Einschlag: Lichtsäule von oben, ein Ring dehnt sich auf den Sprengradius aus, Funken,
## Kamerawackeln.
func _play_blast(center: Vector2) -> void:
	var half_width := _look.pillar_width / 2.0
	var pillar := Polygon2D.new()
	pillar.polygon = PackedVector2Array(
		[
			Vector2(-half_width, -_look.pillar_height),
			Vector2(half_width, -_look.pillar_height),
			Vector2(half_width, 0.0),
			Vector2(-half_width, 0.0),
		]
	)
	pillar.color = _look.pillar_color
	pillar.material = _art.additive_material
	pillar.position = center
	add_child(pillar)
	var ring := Line2D.new()
	ring.closed = true
	ring.width = _look.blast_ring_width
	ring.default_color = _look.blast_ring_color
	ring.position = center
	add_child(ring)
	var set_radius := func(radius: float) -> void:
		ring.points = SoulArt.circle_points(maxf(radius, 0.01), _look.circle_points)
	set_radius.call(0.0)
	var sparks := _burst(
		_look.blast_spark_amount,
		_look.blast_spark_s,
		_look.blast_spark_size,
		_look.blast_spark_speed
	)
	sparks.modulate = _look.blast_ring_color
	sparks.position = center
	add_child(sparks)
	shake_requested.emit(_look.blast_shake_px, _look.blast_shake_ms)
	if not is_inside_tree():
		return
	var fade := pillar.create_tween()
	fade.tween_property(pillar, "modulate:a", 0.0, _look.pillar_ms / 1000.0)
	fade.tween_callback(pillar.queue_free)
	var grow := ring.create_tween()
	grow.tween_method(set_radius, 0.0, _config.blast_radius, _look.blast_ring_ms / 1000.0)
	grow.parallel().tween_property(ring, "modulate:a", 0.0, _look.blast_ring_ms / 1000.0)
	grow.tween_callback(ring.queue_free)


## Ein einmaliger Stoß aus Splittern in alle Richtungen (Knochenweiß), der sich danach entfernt.
func _burst(amount: int, lifetime_s: float, size: float, speed: float) -> GPUParticles2D:
	var burst := SoulArt.sparks(_art, amount, lifetime_s, size, _look.bone_color)
	burst.one_shot = true
	var process := burst.process_material as ParticleProcessMaterial
	process.spread = 180.0
	process.initial_velocity_min = speed
	process.initial_velocity_max = speed
	burst.finished.connect(burst.queue_free)
	return burst


## Ein Zacken: ein Dreieck mit dem Fuß auf dem Punkt und der Spitze nach oben (−y), optional mit
## Umriss.
func _spike(size: Vector2, color: Color, outline_color: Color = Color(0, 0, 0, 0)) -> Polygon2D:
	var half := size.x / 2.0
	var triangle := PackedVector2Array(
		[Vector2(-half, 0.0), Vector2(0.0, -size.y), Vector2(half, 0.0)]
	)
	var spike := Polygon2D.new()
	spike.polygon = triangle
	spike.color = color
	if outline_color.a > 0.0:
		var outline := Line2D.new()
		outline.points = triangle
		outline.closed = true
		outline.width = _look.bone_outline_width
		outline.default_color = outline_color
		spike.add_child(outline)
	return spike


func _hide_all() -> void:
	_cage_id = 0
	_is_closed = false
	_fuse_radius = 0.0
	_announce.visible = false
	_cage_root.visible = false
	_fuse_ring.visible = false
	_fuse_fill.visible = false
	set_process(false)
