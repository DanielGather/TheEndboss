class_name BossMover
extends RefCounted
## Die Bewegung eines Bosses über die Fläche (`tickBossMover` in bossMover.ts in TheIdle, PRD "Boss-
## Bewegung über die Fläche"): wandert zu zufälligen Zielen, fährt weich an und bremst weich ab,
## bleibt im Rand der Arena und wird aus der Figur hinausgeschoben. Allgemein genug für jeden Boss:
## Die Klasse entscheidet nur die Bewegung, nie *wann* ein Telegraph beginnt (das sagt der Aufrufer
## in jedem Schritt, z. B. "mein nächster Angriff kommt in unter 0,5 s"). Reine Funktionen, kein
## Node; der Zufall kommt als `RandomNumberGenerator` herein (Regel 5).


## Ein Schritt der Bewegung. `delta_ms` ist das auf `max_frame_delta_ms` gedeckelte Delta, `speed_
## multiplier` ein Faktor auf das Tempo der Config (die Wut des Warlock: 2,5). Ist
## `should_telegraph` wahr, bremst der Boss mit derselben Beschleunigung auf 0 und wählt kein Ziel;
## sonst fährt er zu seinem Ziel und wählt ein neues, wenn er es erreicht hat oder gerade
## telegraphiert hat. Die Figur ist ein festes Hindernis: Der Boss wird hinausgeschoben, nie die
## Figur (Kontaktschaden ist Sache des Aufrufers).
static func tick(
	state: BossMoverState,
	delta_ms: float,
	arena_size: Vector2,
	boss_radius: float,
	player: CircleHitbox,
	config: BossMovementConfig,
	speed_multiplier: float,
	should_telegraph: bool,
	rng: RandomNumberGenerator
) -> BossMoverState:
	var delta_s := delta_ms / 1000.0
	var speed := config.speed * speed_multiplier
	var max_speed_change := (speed / config.accel_seconds) * delta_s

	if should_telegraph:
		var braked_velocity := Vector2(
			move_toward(state.velocity.x, 0.0, max_speed_change),
			move_toward(state.velocity.y, 0.0, max_speed_change)
		)
		var braked_position := _resolve_position(
			state.position, braked_velocity, delta_s, arena_size, boss_radius, config, player
		)
		return BossMoverState.create(
			braked_position, braked_velocity, BossMoverState.Mode.TELEGRAPHING, state.target
		)

	var target := state.target
	if state.mode != BossMoverState.Mode.WANDERING or _has_reached(state.position, target, config):
		target = _pick_wander_target(state.position, arena_size, boss_radius, config, rng)

	# Liegt der Boss auf dem Ziel, ist die Richtung der Nullvektor (`normalized()` dividiert nicht
	# durch 0) und die Wunschgeschwindigkeit 0.
	var desired_velocity := (target - state.position).normalized() * speed
	var velocity := Vector2(
		move_toward(state.velocity.x, desired_velocity.x, max_speed_change),
		move_toward(state.velocity.y, desired_velocity.y, max_speed_change)
	)
	var next_position := _resolve_position(
		state.position, velocity, delta_s, arena_size, boss_radius, config, player
	)
	return BossMoverState.create(next_position, velocity, BossMoverState.Mode.WANDERING, target)


## Ein Schritt wie `tick`, aber das Ziel ist die Figur (der Deathknight, PRD Boss2 3.1): Der Boss
## fährt auf sie zu, mit derselben Beschleunigung und denselben Rändern; berührt er sie, schiebt ihn
## die Figur auf Abstand wie in `tick`. Ist `should_hold` wahr, bremst er auf 0 (eine Ansage).
static func tick_toward_player(
	state: BossMoverState,
	delta_ms: float,
	arena_size: Vector2,
	boss_radius: float,
	player: CircleHitbox,
	config: BossMovementConfig,
	speed_multiplier: float,
	should_hold: bool
) -> BossMoverState:
	var delta_s := delta_ms / 1000.0
	var speed := config.speed * speed_multiplier
	var max_speed_change := (speed / config.accel_seconds) * delta_s
	var desired_velocity := Vector2.ZERO
	if not should_hold:
		desired_velocity = (player.center - state.position).normalized() * speed
	var velocity := Vector2(
		move_toward(state.velocity.x, desired_velocity.x, max_speed_change),
		move_toward(state.velocity.y, desired_velocity.y, max_speed_change)
	)
	var next_position := _resolve_position(
		state.position, velocity, delta_s, arena_size, boss_radius, config, player
	)
	var mode := BossMoverState.Mode.TELEGRAPHING if should_hold else BossMoverState.Mode.CHASING
	return BossMoverState.create(next_position, velocity, mode, player.center)


static func _has_reached(position: Vector2, target: Vector2, config: BossMovementConfig) -> bool:
	return position.distance_to(target) <= config.target_reached_distance


## Ein zufälliges Ziel im Rand der Arena, mindestens `min_target_distance` vom Standort entfernt.
## Jeder Versuch würfelt erst x, dann y. Passt keiner (zu kleine Arena oder Pech), gilt die vom
## Standort aus am weitesten entfernte Ecke des Rands: Sie ist immer ein sicherer Rückfall.
static func _pick_wander_target(
	current: Vector2,
	arena_size: Vector2,
	boss_radius: float,
	config: BossMovementConfig,
	rng: RandomNumberGenerator
) -> Vector2:
	var margin := boss_radius + config.edge_margin
	assert(margin * 2.0 <= minf(arena_size.x, arena_size.y), "Der Rand passt nicht in die Arena.")
	var min_point := Vector2(margin, margin)
	var max_point := arena_size - min_point

	for attempt in config.max_target_attempts:
		var candidate := Vector2(
			min_point.x + rng.randf() * (max_point.x - min_point.x),
			min_point.y + rng.randf() * (max_point.y - min_point.y)
		)
		if candidate.distance_to(current) >= config.min_target_distance:
			return candidate

	var middle := (min_point + max_point) / 2.0
	return Vector2(
		max_point.x if current.x < middle.x else min_point.x,
		max_point.y if current.y < middle.y else min_point.y
	)


## Die neue Position: ein Schritt mit der Geschwindigkeit, im Rand gehalten; liegt sie in der Figur,
## wird der Boss entlang der Linie von der Figur her auf den Mindestabstand geschoben (liegt er
## genau darauf, nach rechts) und danach wieder im Rand gehalten.
static func _resolve_position(
	position: Vector2,
	velocity: Vector2,
	delta_s: float,
	arena_size: Vector2,
	boss_radius: float,
	config: BossMovementConfig,
	player: CircleHitbox
) -> Vector2:
	var margin := boss_radius + config.edge_margin
	var min_point := Vector2(margin, margin)
	var max_point := arena_size - min_point
	var next_position := (position + velocity * delta_s).clamp(min_point, max_point)

	var min_distance_from_player := boss_radius + player.radius
	var offset := next_position - player.center
	var distance_from_player := offset.length()
	if distance_from_player < min_distance_from_player:
		if distance_from_player == 0.0:
			next_position = player.center + Vector2(min_distance_from_player, 0.0)
		else:
			next_position = (
				player.center + offset * (min_distance_from_player / distance_from_player)
			)
		next_position = next_position.clamp(min_point, max_point)
	return next_position
