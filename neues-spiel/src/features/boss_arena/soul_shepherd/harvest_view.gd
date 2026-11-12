class_name HarvestView
extends Node2D
## Die Seelenernte in der Szene (PRD Boss3_Seelenhirte, Abschnitte 9.4 und 9.5): Bodenkreis in der
## Mitte beim Teleport, drehender Schutzring solange der Boss immun ist, die Zauberleiste über ihm
## (ab `cast_danger_from` rot und pulsierend, in den letzten Sekunden blinkend), die Arena-Färbung
## mit dem Fortschritt, ein weißer Blitz beim fertigen Zauber, beim Abbruch zerspringt die Leiste
## und die Färbung verblasst; erschöpft steht ein Text über dem Boss und kleine Funken fallen. Dazu
## die kurzen Effekte: Abprall-Funken am Schutzring, Splitter eines Ankers, verblassendes Band. Die
## Ansicht führt nur aus; den Zustand gibt die Domain (`SoulHarvest`).

var _look: HarvestLook = null
var _anchor_look: AnchorLook = null
var _art: SoulArt = null
var _tint: AreaTelegraph = null
var _time_s: float = 0.0
var _remaining_ms: float = INF
var _is_channeling: bool = false
var _is_danger: bool = false
var _tint_fade: Tween = null
var _marker: Polygon2D
var _ring: Line2D
var _falling_sparks: GPUParticles2D
var _flash: Polygon2D
var _effects: Node2D

@onready var _cast_bar: EntityHealthBar = %CastBar
@onready var _exhausted_label: Label = %ExhaustedLabel


func setup(look: HarvestLook, anchor_look: AnchorLook, art: SoulArt, tint: AreaTelegraph) -> void:
	_look = look
	_anchor_look = anchor_look
	_art = art
	_tint = tint
	_tint.setup(look.tint_color)
	_marker = Polygon2D.new()
	_marker.polygon = SoulArt.circle_points(look.marker_radius, look.circle_points)
	_marker.color = Color(look.marker_color, look.marker_alpha)
	_marker.material = art.additive_material
	add_child(_marker)
	_ring = Line2D.new()
	_ring.points = SoulArt.circle_points(
		look.immune_ring_radius, look.circle_points, look.immune_ring_arc_ratio
	)
	_ring.width = look.immune_ring_width
	_ring.default_color = look.immune_color
	_ring.material = art.additive_material
	add_child(_ring)
	_falling_sparks = SoulArt.sparks(
		art,
		look.exhausted_spark_amount,
		look.exhausted_spark_s,
		look.spark_size,
		look.exhausted_spark_color
	)
	var falling := _falling_sparks.process_material as ParticleProcessMaterial
	falling.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	falling.emission_sphere_radius = look.immune_ring_radius / 2.0
	falling.direction = Vector3(0.0, 1.0, 0.0)
	falling.spread = 0.0
	falling.initial_velocity_min = look.exhausted_spark_speed
	falling.initial_velocity_max = look.exhausted_spark_speed
	add_child(_falling_sparks)
	_flash = Polygon2D.new()
	_flash.color = look.complete_flash_color
	_flash.visible = false
	add_child(_flash)
	_effects = Node2D.new()
	add_child(_effects)
	_cast_bar.setup(look.cast_bar)
	_exhausted_label.text = look.exhausted_text
	_exhausted_label.add_theme_font_size_override(&"font_size", look.exhausted_font_size_px)
	_exhausted_label.add_theme_color_override(&"font_color", look.exhausted_text_color)
	_exhausted_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hide_all()


func _process(delta: float) -> void:
	_time_s += delta
	_ring.rotation = TAU * _look.immune_ring_spin_hz * _time_s
	if not _is_channeling:
		return
	var pulse := 0.5 + 0.5 * sin(TAU * _look.danger_pulse_hz * _time_s)
	_cast_bar.modulate.a = lerpf(_look.danger_pulse_min_alpha, 1.0, pulse) if _is_danger else 1.0
	var is_last := _remaining_ms <= _look.last_seconds * 1000.0
	var blink_off := is_last and fmod(_time_s * _look.last_seconds_blink_hz, 1.0) >= 0.5
	_cast_bar.visible = not blink_off


## Zeigt die Ernte (oder nichts, wenn keine läuft) am Boss und in der Arena dieser Größe.
func show_harvest(harvest: SoulHarvest, boss_position: Vector2, arena_size: Vector2) -> void:
	if harvest == null:
		_hide_all()
		return
	var state := harvest.get_state()
	_marker.visible = state == SoulHarvest.State.MARKER
	_marker.position = harvest.get_center()
	_ring.visible = harvest.is_boss_immune()
	_ring.position = boss_position
	_is_channeling = state == SoulHarvest.State.CHANNELING
	_remaining_ms = harvest.get_cast_remaining_ms()
	set_process(true)
	if _is_channeling:
		_show_cast(harvest.get_cast_progress(), boss_position, arena_size)
	else:
		_cast_bar.visible = false
	var is_exhausted := state == SoulHarvest.State.EXHAUSTED
	_exhausted_label.visible = is_exhausted
	_exhausted_label.position = (
		boss_position + _look.exhausted_text_offset - Vector2(_exhausted_label.size.x / 2.0, 0.0)
	)
	_falling_sparks.position = boss_position
	_falling_sparks.emitting = is_exhausted and _look.exhausted_spark_amount > 0
	if harvest.consume_cast_completed():
		_play_flash(arena_size)
	if harvest.consume_cast_interrupted():
		_burst(boss_position, _look.shatter_amount, _look.shatter_s, _look.shatter_speed)
		_fade_tint(arena_size)


## Läuft der Zauber in seinen letzten Sekunden (die Kamera soll wackeln)?
func is_in_last_seconds() -> bool:
	return _is_channeling and _remaining_ms <= _look.last_seconds * 1000.0


## Ein Feuerball prallt am Schutzring ab: kleiner Funkenstoß an der Stelle.
func deflect(at: Vector2) -> void:
	_burst(at, _look.deflect_spark_amount, _look.deflect_spark_s, _look.deflect_spark_speed)


## Ein Anker zerspringt: Splitter an seiner Stelle; sein Band verblasst.
func shatter_anchor(at: Vector2, band_points: PackedVector2Array) -> void:
	var look := _anchor_look
	_burst(at, look.shard_amount, look.shard_s, look.shard_speed)
	var band := Line2D.new()
	band.position = at
	band.points = band_points
	band.width = look.band_core_width
	band.default_color = look.band_core_color
	_effects.add_child(band)
	var fade := band.create_tween()
	fade.tween_property(band, "modulate:a", 0.0, look.band_fade_ms / 1000.0)
	fade.tween_callback(band.queue_free)


func _show_cast(progress: float, boss_position: Vector2, arena_size: Vector2) -> void:
	if _tint_fade != null:
		_tint_fade.kill()
		_tint_fade = null
	# Sichtbar; das Blinken der letzten Sekunden schaltet `_process` danach im selben Frame.
	_cast_bar.visible = true
	_cast_bar.position = boss_position
	var is_danger := progress >= _look.cast_danger_from
	if is_danger != _is_danger:
		_is_danger = is_danger
		_cast_bar.setup(_look.cast_bar_danger if is_danger else _look.cast_bar)
	_cast_bar.show_fraction(progress)
	_tint.show_progress(progress, arena_size)


func _hide_all() -> void:
	_marker.visible = false
	_ring.visible = false
	_cast_bar.visible = false
	_exhausted_label.visible = false
	_falling_sparks.emitting = false
	_is_channeling = false
	_remaining_ms = INF
	set_process(false)


## Der Zauber ist fertig: ein weißer Blitz über der ganzen Arena.
func _play_flash(arena_size: Vector2) -> void:
	_flash.polygon = PackedVector2Array(
		[Vector2.ZERO, Vector2(arena_size.x, 0.0), arena_size, Vector2(0.0, arena_size.y)]
	)
	_flash.visible = true
	_flash.modulate.a = 1.0
	if not is_inside_tree():
		_flash.visible = false
		return
	var fade := create_tween()
	fade.tween_property(_flash, "modulate:a", 0.0, _look.complete_flash_ms / 1000.0)
	fade.tween_callback(func() -> void: _flash.visible = false)


## Der Zauber bricht ab: Die Arena-Färbung verblasst.
func _fade_tint(arena_size: Vector2) -> void:
	if not is_inside_tree():
		_tint.show_progress(0.0, arena_size)
		return
	var start := _tint.get_progress()
	_tint_fade = create_tween()
	_tint_fade.tween_method(
		func(progress: float) -> void: _tint.show_progress(progress, arena_size),
		start,
		0.0,
		_look.interrupt_fade_ms / 1000.0
	)


## Ein einmaliger Funkenstoß nach allen Seiten, der sich danach selbst entfernt.
func _burst(at: Vector2, amount: int, seconds: float, speed: float) -> void:
	if amount <= 0:
		return
	var burst := SoulArt.sparks(_art, amount, seconds, _look.spark_size, _look.immune_color)
	burst.position = at
	burst.one_shot = true
	var process := burst.process_material as ParticleProcessMaterial
	process.spread = 180.0
	process.initial_velocity_min = speed
	process.initial_velocity_max = speed
	_effects.add_child(burst)
	burst.finished.connect(burst.queue_free)
