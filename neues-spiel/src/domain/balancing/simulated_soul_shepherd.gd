class_name SimulatedSoulShepherd
extends SimulatedBoss
## Der Seelenhirte in der Simulation: der echte `SoulShepherdState` mit dem Profil der Figur und dem
## Leben seiner Stufe, so wie ihn `SoulShepherdBoss` in der Arena anlegt und anspricht (Ziele samt
## Seelen, Ankern, Käfig und Schildträgern, Immunität in der Ernte, keine Heilung bei Fehlschuss,
## Seelenkälte und Seelenbrand auf die Heilung der Figur, Käfig als Grenze).
##
## Zielwahl wie ein Spieler: in der Seelenernte die Anker (einer nach dem anderen, der Boss ist
## immun), sonst Seelen und Schildträger, sonst der Boss.

var _state: SoulShepherdState


static func create(
	gameplay: SoulShepherdGameplayConfig,
	visual: SoulShepherdVisualConfig,
	start_position: Vector2,
	profile: PlayerCombatProfile,
	tier_modifiers: BossTierModifiers
) -> SimulatedSoulShepherd:
	var boss := SimulatedSoulShepherd.new()
	boss._state = SoulShepherdState.create(
		gameplay, visual, start_position, profile, tier_modifiers.target_hp_multiplier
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


func get_targets() -> Array[CombatTarget]:
	if _state.is_defeated():
		return []
	return _state.get_targets(BOSS_TARGET_ID)


func choose_aim_target() -> CombatTarget:
	var targets := get_targets()
	for kind: CombatTarget.Kind in [CombatTarget.Kind.ANCHOR, CombatTarget.Kind.ADD]:
		for target in targets:
			if target.kind == kind:
				return target
	for target in targets:
		if target.kind == CombatTarget.Kind.BOSS:
			return target
	return null


func take_damage_on(target_id: int, amount: float) -> void:
	_state.take_damage_on(target_id, amount, BOSS_TARGET_ID)


func deflects_hit(target_id: int) -> bool:
	return target_id == BOSS_TARGET_ID and _state.is_immune()


func get_damage_taken_multiplier(target_id: int) -> float:
	return _state.get_damage_taken_multiplier() if target_id == BOSS_TARGET_ID else 1.0


func heals_on_player_miss() -> bool:
	return false


func get_contact_hitboxes() -> Array[CircleHitbox]:
	return _state.get_contact_hitboxes()


func get_player_healing_multiplier() -> float:
	return _state.get_player_healing_multiplier()


func get_player_constraint() -> PlayerConstraint:
	return _state.get_player_constraint()
