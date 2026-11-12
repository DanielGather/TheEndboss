class_name SoulEffects
extends RefCounted
## Die kurzen Effekte der Opferseele (PRD Boss3_Seelenhirte, Abschnitt 9.3) als Knoten, die sich
## nach ihrer Dauer selbst entfernen: der Tod der Seele (Ghostfire-Todesclip und Funkenstoß) und
## ihre Ankunft (ein heller Ring, der sich auf den Boss zusammenzieht).


## Der Tod einer Seele an dieser Stelle.
static func death(look: SoulLook, art: SoulArt, at: Vector2) -> Node2D:
	var effect := Node2D.new()
	effect.position = at
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = art.frames
	sprite.centered = false
	sprite.offset = -look.anchor_px
	sprite.scale = Vector2.ONE * look.scale
	sprite.modulate = look.tint
	sprite.play(SoulArt.CLIP_DEATH)
	effect.add_child(sprite)
	var burst := SoulArt.sparks(
		art, look.death_burst_amount, look.death_burst_s, look.trail_size, look.glow_color
	)
	burst.one_shot = true
	var process := burst.process_material as ParticleProcessMaterial
	process.spread = 180.0
	process.initial_velocity_min = look.death_burst_speed
	process.initial_velocity_max = look.death_burst_speed
	effect.add_child(burst)
	var clip_s := SpriteSheetMath.get_animation_duration_ms(
		look.death.frames.size(), look.death.fps
	)
	_free_after(effect, maxf(clip_s / 1000.0, look.death_burst_s))
	return effect


## Die Ankunft einer Seele: ein Ring zieht sich vom Startradius auf `boss_radius` zusammen.
static func arrival(look: SoulLook, art: SoulArt, at: Vector2, boss_radius: float) -> Node2D:
	var ring := Line2D.new()
	ring.position = at
	ring.closed = true
	ring.width = look.arrival_ring_width
	ring.default_color = look.arrival_ring_color
	ring.material = art.additive_material
	var set_radius := func(radius: float) -> void:
		ring.points = SoulArt.circle_points(radius, look.circle_points)
	set_radius.call(look.arrival_ring_start_radius)
	ring.ready.connect(
		func() -> void:
			var shrink := ring.create_tween()
			shrink.tween_method(
				set_radius,
				look.arrival_ring_start_radius,
				boss_radius,
				look.arrival_ring_ms / 1000.0
			)
			shrink.tween_callback(ring.queue_free)
	)
	return ring


static func _free_after(node: Node, seconds: float) -> void:
	node.ready.connect(
		func() -> void: node.get_tree().create_timer(seconds).timeout.connect(node.queue_free)
	)
