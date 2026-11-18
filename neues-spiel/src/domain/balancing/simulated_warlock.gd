class_name SimulatedWarlock
extends SimulatedBoss
## Der Warlock in der Simulation: der echte `WarlockBossState` mit den Faktoren seiner Stufe, so
## wie ihn `WarlockBoss` in der Arena anlegt und anspricht.

var _state: WarlockBossState


## Der Warlock auf dieser Position mit Leben und Heilung bei Fehlschuss seiner Stufe.
static func create(
	gameplay: WarlockGameplayConfig,
	visual: WarlockVisualConfig,
	start_position: Vector2,
	tier_modifiers: BossTierModifiers
) -> SimulatedWarlock:
	var boss := SimulatedWarlock.new()
	boss._state = WarlockBossState.create(
		gameplay,
		visual,
		start_position,
		tier_modifiers.target_hp_multiplier,
		tier_modifiers.miss_heal_multiplier
	)
	return boss


func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	if _state.is_defeated():
		return 0.0
	return _state.advance(delta_ms, player, arena_size, rng)


func set_hit_filter(hit_filter: PlayerHitFilter) -> void:
	_state.hit_filter = hit_filter


func is_defeated() -> bool:
	return _state.is_defeated()


func is_targetable() -> bool:
	return _state.is_targetable()


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func get_target_velocity(_target_id: int) -> Vector2:
	return _state.get_velocity()


func take_damage_on(_target_id: int, amount: float) -> void:
	_state.take_damage(amount)


func get_damage_taken_multiplier(_target_id: int) -> float:
	return _state.get_damage_taken_multiplier()


func heal_on_player_miss() -> void:
	_state.heal_on_player_miss(1)


## Der Zustand (für Tests).
func get_state() -> WarlockBossState:
	return _state
