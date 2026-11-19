class_name SimulatedDeathknight
extends SimulatedBoss
## Der Deathknight in der Simulation: der echte `DeathknightState` mit den Faktoren seiner Stufe, so
## wie ihn `DeathknightBoss` in der Arena anlegt. Er läuft der Figur nach; sein Flächenzauber ist
## ein Schadens-Check (tödlich, wenn das Schild nicht rechtzeitig bricht) und geht nie durch den
## Filter. Das volle Leben der Figur (aus ihrem Profil wie in der Arena) bestimmt den Schaden der
## Frostnova.

var _state: DeathknightState


static func create(
	config: DeathknightConfig,
	start_position: Vector2,
	tier_modifiers: BossTierModifiers,
	player_max_hp: float
) -> SimulatedDeathknight:
	var boss := SimulatedDeathknight.new()
	boss._state = DeathknightState.create(
		config,
		start_position,
		tier_modifiers.target_hp_multiplier,
		tier_modifiers.miss_heal_multiplier,
		player_max_hp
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


## Die Fessel des Todesgriffs.
func get_player_constraint() -> PlayerConstraint:
	return _state.get_player_constraint()


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


## Der Boss und, solange die Kette des Todesgriffs hängt, ihr Glied.
func get_targets() -> Array[CombatTarget]:
	return _state.get_targets(BOSS_TARGET_ID)


## Hängt die Kette, schießt die Figur auf ihr Glied, sonst auf den Boss.
func choose_aim_target() -> CombatTarget:
	var targets := get_targets()
	for target in targets:
		if target.kind == CombatTarget.Kind.CHAIN:
			return target
	return targets[0] if not targets.is_empty() else null


func take_damage_on(target_id: int, amount: float) -> void:
	_state.take_damage_on(target_id, amount, BOSS_TARGET_ID)


func heal_on_player_miss() -> void:
	_state.heal_on_player_miss(1)
