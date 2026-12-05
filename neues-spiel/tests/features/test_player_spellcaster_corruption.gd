extends ArenaCombatTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 8): Aderlass zahlt je freigegebenem Wurf Leben
# (nie die Barriere), Instabil lässt ihn doppelt kommen oder ausfallen. Seit Etappe 9 verpufft ein
# ausgefallener Wurf sichtbar an der Stabspitze (`CastFizzle`).
const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"


func _caster_with_bonuses(
	arena: BossArena, bonuses: Array[CorruptionBonusDef]
) -> PlayerSpellcaster:
	var effects: Array[AbilityUpgradeEffect] = []
	for bonus in bonuses:
		effects.append(CorruptionBonusEffect.create(bonus, Element.Kind.NONE))
	var spell := ChainLightningArenaSpell.create(
		load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig,
		BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.LIGHTNING)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())
	return caster


func _unstable(double_percent: float, fizzle_percent: float) -> UnstableBonusDef:
	var unstable := (
		GameState.game_content.runes.corruption.get_bonus(&"unstable").duplicate()
		as UnstableBonusDef
	)
	unstable.double_chance_percent = double_percent
	unstable.fizzle_chance_percent = fizzle_percent
	return unstable


func test_bloodletting_costs_life_per_cast_in_the_arena() -> void:
	var arena := build_arena()
	var bloodletting := GameState.game_content.runes.corruption.get_bonus(&"bloodletting")
	var caster := _caster_with_bonuses(arena, [bloodletting] as Array[CorruptionBonusDef])
	var vitals := PlayerVitals.create(500.0)
	caster._vitals = vitals

	caster.launch_at(player_of(arena).position + Vector2(400.0, 0.0))

	var cost := (bloodletting as BloodlettingBonusDef).life_cost_percent / 100.0
	assert_almost_eq(vitals.hp, 500.0 * (1.0 - cost), 0.0001)


func test_unstable_doubles_or_drops_a_cast_in_the_arena() -> void:
	var arena := build_arena()
	var aim := player_of(arena).position + Vector2(400.0, 0.0)
	var doubling := _caster_with_bonuses(
		arena, [_unstable(100.0, 0.0)] as Array[CorruptionBonusDef]
	)
	doubling.launch_at(aim)
	assert_eq(doubling._pending_strikes.size(), 2)
	assert_ne(doubling._pending_strikes[1].aim_point, aim, "die zweite Kopie ist gedreht")

	var dropping := _caster_with_bonuses(
		arena, [_unstable(0.0, 100.0)] as Array[CorruptionBonusDef]
	)
	dropping.launch_at(aim)
	assert_eq(dropping._pending_strikes.size(), 0)


func test_the_arena_gives_its_vitals_to_the_spellcaster() -> void:
	var arena := build_arena()

	assert_same(arena._caster._vitals, arena._vitals)


func test_a_dropped_cast_fizzles_at_the_staff_tip() -> void:
	var arena := build_arena()
	var player := player_of(arena)
	var dropping := _caster_with_bonuses(
		arena, [_unstable(0.0, 100.0)] as Array[CorruptionBonusDef]
	)

	dropping.launch_at(player.position + Vector2(400.0, 0.0))

	var fizzles := player.get_parent().find_children("*", "CastFizzle", false, false)
	assert_eq(fizzles.size(), 1)
	assert_eq((fizzles[0] as CastFizzle).position, player.get_muzzle_position())


func test_a_cast_that_comes_does_not_fizzle() -> void:
	var arena := build_arena()
	var player := player_of(arena)
	var doubling := _caster_with_bonuses(
		arena, [_unstable(100.0, 0.0)] as Array[CorruptionBonusDef]
	)

	doubling.launch_at(player.position + Vector2(400.0, 0.0))

	assert_eq(player.get_parent().find_children("*", "CastFizzle", false, false).size(), 0)
