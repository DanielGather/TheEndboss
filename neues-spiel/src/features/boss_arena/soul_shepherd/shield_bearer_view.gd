class_name ShieldBearerView
extends Node2D
## Ein Schildträger (PRD Boss3_Seelenhirte, Abschnitte 8.2 und 9.8). Zuerst glüht ein Bodenkreis in
## Knochenweiß, dann erscheint aus ihm der Ritter (Black Knight_B) mit einer eigenen Leiste und
## blendet ein. Er läuft (`walk`) oder steht (`idle`) und schaut immer zur Figur.
##
## Fängt er einen Feuerball ab, spielt `block`, dazu ein weißer Bogen vor dem Schild (zur Figur
## hin) und Funken. Optional führt eine dünne Wachlinie zum Boss. Beim Tod spielt `death`, dann
## blendet er aus und entfernt sich selbst. Die Ansicht führt nur aus; die Ansichten kommen aus
## einem Pool.

var _look: ShieldBearerLook = null
var _art: SoulArt = null
var _bearer_id: int = 0
var _is_guarding: bool = false
var _spawn_fill: Polygon2D
var _spawn_ring: Line2D
var _sprite: AnimatedSprite2D
var _health_bar: EntityHealthBar
var _guard_line: Line2D


func setup(
	look: ShieldBearerLook, frames: SpriteFrames, art: SoulArt, health_bar_scene: PackedScene
) -> void:
	_look = look
	_art = art
	_guard_line = Line2D.new()
	_guard_line.width = look.guard_line_width
	_guard_line.default_color = look.guard_line_color
	add_child(_guard_line)
	var circle := SoulArt.circle_points(look.spawn_radius, look.circle_points)
	_spawn_fill = Polygon2D.new()
	_spawn_fill.polygon = circle
	_spawn_fill.color = Color(look.spawn_color, look.spawn_fill_alpha)
	add_child(_spawn_fill)
	_spawn_ring = Line2D.new()
	_spawn_ring.points = circle
	_spawn_ring.closed = true
	_spawn_ring.width = look.spawn_ring_width
	_spawn_ring.default_color = look.spawn_color
	add_child(_spawn_ring)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.offset = -look.anchor_px
	_sprite.centered = false
	_sprite.scale = Vector2.ONE * look.scale
	add_child(_sprite)
	_health_bar = health_bar_scene.instantiate() as EntityHealthBar
	add_child(_health_bar)
	_health_bar.setup(look.health_bar)
	release()


## Zeigt den Schildträger der Domain: Bodenkreis oder Ritter, der zur Figur schaut.
func show_bearer(bearer: ShieldBearer, player_position: Vector2, boss_position: Vector2) -> void:
	if _bearer_id != bearer.id:
		_bearer_id = bearer.id
		_is_guarding = false
	position = bearer.position
	visible = true
	var is_spawning := bearer.state == ShieldBearer.State.SPAWNING
	_spawn_fill.visible = is_spawning
	_spawn_ring.visible = is_spawning
	_sprite.visible = not is_spawning
	_health_bar.visible = not is_spawning
	_guard_line.visible = _look.show_guard_line and not is_spawning
	if is_spawning:
		return
	if not _is_guarding:
		_is_guarding = true
		_fade_in()
	var facing_sign := 1.0 if player_position.x >= bearer.position.x else -1.0
	_sprite.scale = Vector2(_look.scale * facing_sign, _look.scale)
	_health_bar.show_health(bearer.hp, bearer.max_hp)
	_guard_line.points = PackedVector2Array([Vector2.ZERO, boss_position - bearer.position])
	if _sprite.animation == ShieldBearerLook.CLIP_BLOCK and _sprite.is_playing():
		return
	var is_moving := bearer.velocity.length() > _look.stationary_speed_threshold
	var clip := ShieldBearerLook.CLIP_WALK if is_moving else ShieldBearerLook.CLIP_IDLE
	if _sprite.animation != clip or not _sprite.is_playing():
		_sprite.play(clip)


## Er hat einen Feuerball abgefangen: `block` von vorn, ein weißer Bogen zur Figur hin, Funken.
func play_block(player_position: Vector2) -> void:
	_sprite.play(ShieldBearerLook.CLIP_BLOCK)
	_sprite.set_frame_and_progress(0, 0.0)
	var toward := (player_position - position).angle()
	var half_arc := deg_to_rad(_look.block_arc_deg) / 2.0
	var arc := Line2D.new()
	arc.width = _look.block_arc_width
	arc.default_color = _look.block_arc_color
	arc.material = _art.additive_material
	arc.points = SoulArt.circle_points(
		_look.block_arc_radius, _look.circle_points, _look.block_arc_deg / 360.0
	)
	arc.rotation = toward - half_arc
	add_child(arc)
	var sparks := SoulArt.sparks(
		_art,
		_look.block_spark_amount,
		_look.block_spark_s,
		_look.block_spark_size,
		_look.block_arc_color
	)
	sparks.one_shot = true
	var process := sparks.process_material as ParticleProcessMaterial
	process.direction = Vector3(cos(toward), sin(toward), 0.0)
	process.spread = _look.block_arc_deg / 2.0
	process.initial_velocity_min = _look.block_spark_speed
	process.initial_velocity_max = _look.block_spark_speed
	sparks.position = Vector2.from_angle(toward) * _look.block_arc_radius
	sparks.finished.connect(sparks.queue_free)
	add_child(sparks)
	if not is_inside_tree():
		return
	get_tree().create_timer(_look.block_arc_ms / 1000.0).timeout.connect(arc.queue_free)


## Der Tod: `death` spielt einmal, danach blendet er aus und entfernt sich (nicht zurück in den
## Pool).
func play_death() -> void:
	_bearer_id = 0
	_health_bar.visible = false
	_guard_line.visible = false
	_sprite.play(ShieldBearerLook.CLIP_DEATH)
	if not is_inside_tree():
		queue_free()
		return
	var fade := create_tween()
	fade.tween_interval(_look.get_death_duration_ms() / 1000.0)
	fade.tween_property(self, "modulate:a", 0.0, _look.death_fade_ms / 1000.0)
	fade.tween_callback(queue_free)


func get_bearer_id() -> int:
	return _bearer_id


## Der Name der laufenden Animation.
func get_animation_name() -> StringName:
	return _sprite.animation


func is_facing_right() -> bool:
	return _sprite.scale.x > 0.0


## Zurück in den Pool.
func release() -> void:
	_bearer_id = 0
	_is_guarding = false
	visible = false
	modulate = Color.WHITE
	_sprite.play(ShieldBearerLook.CLIP_IDLE)


func _fade_in() -> void:
	_sprite.modulate.a = 0.0
	if not is_inside_tree():
		_sprite.modulate.a = 1.0
		return
	var fade := _sprite.create_tween()
	fade.tween_property(_sprite, "modulate:a", 1.0, _look.fade_in_ms / 1000.0)
