extends ArenaCombatTestCase
# PRD Kettenblitz/Pulsschlag 4.2, Etappe 1: Das Zaubern der Figur sitzt im `PlayerSpellcaster`,
# nicht mehr in der Arena. Reiner Umbau: Werte aus den Endwerten (Regel 9), Abklingzeit der Waffe,
# Treffer per Signal weitergereicht.

const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"


func _caster_of(arena: BossArena) -> PlayerSpellcaster:
	return arena._caster


func test_the_arena_casts_through_a_spellcaster_in_the_world() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)

	assert_not_null(caster)
	assert_same(caster.get_parent(), weapon_of(arena).get_parent())


func test_the_stats_come_from_the_final_stats() -> void:
	var arena := build_arena()
	var final_stats := GameState.get_final_stats()

	var stats := _caster_of(arena).get_stats()

	assert_eq(stats.damage, final_stats.attack_damage.total)
	assert_eq(stats.crit_chance, final_stats.crit_chance.total)
	assert_eq(stats.crit_damage, final_stats.crit_damage.total)
	assert_eq(stats.cooldown_reduction, final_stats.cooldown_reduction.total)


func test_a_cast_starts_the_cooldown_of_the_weapon() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)
	assert_true(caster.can_cast())

	caster.try_cast_at(Vector2(1500.0, 500.0))

	assert_false(caster.can_cast())
	assert_same(caster.get_cooldown(), weapon_of(arena).get_cooldown())
	var reduction := GameState.get_final_stats().cooldown_reduction.total
	var expected := weapon_of(arena).get_cooldown_duration_ms(reduction)
	assert_almost_eq(caster.get_cooldown_duration_ms(), expected, 0.001)


func test_the_base_cooldown_is_the_one_of_the_fireball() -> void:
	var arena := build_arena()

	var base_s := weapon_of(arena).fireball_config.base_cooldown_s
	assert_eq(_caster_of(arena).get_base_cooldown_s(), base_s)


func test_hits_and_misses_of_the_weapon_are_passed_on() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)
	watch_signals(caster)
	var roll := DamageRoll.create(10.0, false)

	weapon_of(arena).hit_registered.emit(Vector2(1.0, 2.0), roll, 0)
	weapon_of(arena).effect_hit_registered.emit(Vector2(1.0, 2.0), roll, 0.5, 0)
	weapon_of(arena).fireball_missed.emit(Vector2(3.0, 4.0))

	assert_signal_emitted_with_parameters(caster, "hit_registered", [Vector2(1.0, 2.0), roll, 0])
	assert_signal_emitted_with_parameters(
		caster, "effect_hit_registered", [Vector2(1.0, 2.0), roll, 0.5, 0]
	)
	assert_signal_emitted_with_parameters(caster, "missed", [Vector2(3.0, 4.0)])


func test_a_shortened_cooldown_shortens_the_weapon() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)
	weapon_of(arena).get_cooldown().start_ms(1000.0)

	caster.shorten_cooldown(150.0)

	assert_eq(weapon_of(arena).get_cooldown().get_remaining_ms(), 850.0)


# PRD Kettenblitz/Pulsschlag 5.1, Etappe 3: Mit dem Kettenblitz trifft ein freigegebener Wurf im
# nächsten Frame mit dessen Zielen. Der erste Einschlag ist ein Treffer, die erneuten Einschläge im
# selben Ziel kommen als Effekt-Treffer; einen Fehlschuss (Heilung des Warlocks) gibt es nie.
func test_a_chain_lightning_strikes_in_the_next_frame_and_never_misses() -> void:
	var arena := build_arena()
	var config := load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig
	var spell := ChainLightningArenaSpell.create(
		config, BossFireballBoost.from_effects([], null, 0.0, Element.Kind.LIGHTNING)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())
	watch_signals(caster)
	var muzzle := player_of(arena).get_muzzle_position()
	var boss := CombatTarget.create(
		3, CircleHitbox.create(muzzle + Vector2(300.0, 0.0), 30.0), CombatTarget.Kind.BOSS
	)

	caster.launch_at(muzzle + Vector2(600.0, 0.0))
	assert_signal_not_emitted(caster, "hit_registered")
	caster.advance(16.0, Rect2(-5000.0, -5000.0, 10000.0, 10000.0), [boss])

	assert_signal_emit_count(caster, "hit_registered", 1)
	assert_signal_emit_count(caster, "effect_hit_registered", config.jump_count)
	assert_signal_not_emitted(caster, "missed")
	assert_eq(caster.get_boost().element, Element.Kind.LIGHTNING)
