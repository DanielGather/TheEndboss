class_name SimulatedArchivist
extends SimulatedBoss
## Der Archivar in der Simulation: der echte `ArchivistState` mit den Faktoren seiner Stufe. Die
## Figur bricht die Siegel und den richtigen Kristall. Bis Etappe 8 wehrt das Spiegelschild nur ab,
## der Boden zerbricht nicht, und Korridor und Labyrinth vergehen ohne Schaden.

var _state: ArchivistState


static func create(
	gameplay: ArchivistGameplayConfig,
	visual: ArchivistVisualConfig,
	start_position: Vector2,
	profile: PlayerCombatProfile,
	tier_modifiers: BossTierModifiers
) -> SimulatedArchivist:
	var boss := SimulatedArchivist.new()
	boss._state = ArchivistState.create(
		gameplay, visual, start_position, profile, tier_modifiers.target_hp_multiplier
	)
	boss._state.has_terrain = false
	return boss


func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	_state.rng = rng
	return _state.advance(delta_ms, player, arena_size)


func pull_mechanic_hits() -> Array[MechanicHit]:
	return _state.pull_mechanic_hits()


func set_hit_filter(hit_filter: PlayerHitFilter) -> void:
	_state.hit_filter = hit_filter


func is_defeated() -> bool:
	return _state.is_defeated()


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func get_targets() -> Array[CombatTarget]:
	var targets := super.get_targets()
	targets.append_array(_state.get_object_targets())
	return targets


func choose_aim_target() -> CombatTarget:
	var wanted_id := BOSS_TARGET_ID
	var sigil := _state.get_sigil()
	if _state.get_seals() != null:
		wanted_id = ArchivistState.FIRST_SEAL_ID + _state.get_seals().get_next_seal()
	elif sigil != null and sigil.get_step() == SigilMemory.Step.CRYSTALS:
		wanted_id = ArchivistState.FIRST_CRYSTAL_ID + sigil.get_right_crystal()
	for target in get_targets():
		if target.target_id == wanted_id:
			return target
	return null


func get_player_healing_multiplier() -> float:
	return _state.get_player_healing_multiplier()


func get_contact_hitboxes() -> Array[CircleHitbox]:
	if not _state.has_contact_damage():
		return []
	return super.get_contact_hitboxes()


func take_damage_on(target_id: int, amount: float) -> void:
	if target_id >= ArchivistState.FIRST_LANTERN_ID:
		_state.light_lantern(target_id - ArchivistState.FIRST_LANTERN_ID)
		return
	if target_id >= ArchivistState.FIRST_CRYSTAL_ID:
		_state.hit_crystal(target_id - ArchivistState.FIRST_CRYSTAL_ID)
		return
	if target_id != BOSS_TARGET_ID:
		_state.hit_seal(target_id - ArchivistState.FIRST_SEAL_ID)
		return
	_state.take_damage(amount)


func deflects_hit(target_id: int) -> bool:
	if target_id != BOSS_TARGET_ID:
		return false
	return _state.is_immune() or _state.is_protected() or _state.get_mirror().is_active()


func heals_on_player_miss() -> bool:
	return false
