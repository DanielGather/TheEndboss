class_name SimulatedDeathknight
extends SimulatedBoss
## Der Deathknight in der Simulation: der echte `DeathknightState` mit den Faktoren seiner Stufe, so
## wie ihn `DeathknightBoss` in der Arena anlegt. Er läuft der Figur nach; sein Flächenzauber ist
## ein Schadens-Check (tödlich, wenn das Schild nicht rechtzeitig bricht) und geht nie durch den
## Filter.

var _state: DeathknightState


static func create(
	config: DeathknightConfig, start_position: Vector2, tier_modifiers: BossTierModifiers
) -> SimulatedDeathknight:
	var boss := SimulatedDeathknight.new()
	boss._state = DeathknightState.create(
		config,
		start_position,
		tier_modifiers.target_hp_multiplier,
		tier_modifiers.miss_heal_multiplier
	)
	return boss


func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, _rng: RandomNumberGenerator
) -> float:
	if _state.is_defeated():
		return 0.0
	return _state.advance(delta_ms, player, arena_size)


func set_hit_filter(hit_filter: PlayerHitFilter) -> void:
	_state.hit_filter = hit_filter


func is_defeated() -> bool:
	return _state.is_defeated()


## Die Fessel des Todesgriffs.
func get_player_constraint() -> PlayerConstraint:
	return _state.get_player_constraint()


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func take_damage_on(_target_id: int, amount: float) -> void:
	_state.take_damage(amount)


func heal_on_player_miss() -> void:
	_state.heal_on_player_miss(1)
