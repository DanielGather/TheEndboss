extends ArenaCombatTestCase

# Neu (PRD Elemente und Zustände 6.6, Etappe 6a): Brand, Schock und Frostleiste im Boss-Kampf. Die
# Treffer des Feuerballs haben das Element aus `BossFireballBoost` (Feuer oder das der
# Wechsel-Rune), Kunstwerke sind immer Feuer. Brand-Takte laufen durch den Faktor des Ziels, lösen
# Lebensraub mit dem Brand-Koeffizienten aus und prallen an Abwehr (immun, Schild) ab wie Treffer.
# Das Übungsziel nimmt Zustände an; Takte zählen dort nicht als Treffer. Werte aus der echten
# Config.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const PracticeTargetScene = preload("res://src/features/boss_arena/practice_target.tscn")
const DeathknightArenaScene = preload("res://src/features/boss_arena/deathknight_arena.tscn")
const STAFF: String = "staff-1"
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const TOLERANCE: float = 0.0001
## Genug Frames für einen Brand-Takt (500 ms), nicht für zwei.
const FRAMES_FOR_ONE_TICK: int = 40

var _rules: StatusEffectConfig


func before_all() -> void:
	super.before_all()
	_rules = load(CONFIG_PATH) as StatusEffectConfig


func _boost(element: Element.Kind, status_power_bonus: float = 0.0) -> BossFireballBoost:
	var boost := BossFireballBoost.new()
	boost.element = element
	boost.status_power_bonus = status_power_bonus
	return boost


func _fake_boss() -> FakeMultiTargetBoss:
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	boss.targets = [CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS)]
	return boss


func _glue(boost: BossFireballBoost, boss: BossCharacter) -> BossArenaConditions:
	return BossArenaConditions.create(_rules, boost, 0.0, boss, null)


func _tick_of(hit_damage: float, status_power: float = 0.0) -> float:
	return (
		hit_damage
		* _rules.burn_base_damage_per_s_percent
		/ 100.0
		* (1.0 + status_power)
		* _rules.burn_tick_ms
		/ 1000.0
	)


func test_a_lightning_fireball_shocks_the_boss_for_stronger_crits() -> void:
	var boss := _fake_boss()
	var glue := _glue(_boost(Element.Kind.LIGHTNING), boss)

	glue.register_hit(BOSS, DamageRoll.create(10.0, false), false)

	var bonus := 1.0 + _rules.shock_crit_damage_bonus_percent / 100.0
	assert_almost_eq(
		glue.boost_hit(BOSS, DamageRoll.create(20.0, true)).damage, 20.0 * bonus, TOLERANCE
	)
	assert_eq(glue.boost_hit(BOSS, DamageRoll.create(20.0, false)).damage, 20.0)
	assert_eq(glue.advance(_rules.burn_tick_ms, boss.targets).size(), 0, "kein Brand")


func test_artwork_hits_stay_fire_even_with_a_conversion_rune() -> void:
	var boss := _fake_boss()
	var glue := _glue(_boost(Element.Kind.LIGHTNING, 0.5), boss)

	glue.register_hit(BOSS, DamageRoll.create(100.0, false), true)

	assert_eq(glue.boost_hit(BOSS, DamageRoll.create(20.0, true)).damage, 20.0, "kein Schock")
	var ticks := glue.advance(_rules.burn_tick_ms, boss.targets)
	assert_eq(ticks.size(), 1)
	assert_almost_eq(ticks[0].damage, _tick_of(100.0), TOLERANCE, "ohne Zuschlag der Rune")


func test_the_rune_bonus_strengthens_the_burn_of_the_fireball() -> void:
	var boss := _fake_boss()
	var glue := BossArenaConditions.create(_rules, _boost(Element.Kind.FIRE, 0.5), 0.2, boss, null)

	glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)

	var ticks := glue.advance(_rules.burn_tick_ms, boss.targets)
	assert_almost_eq(ticks[0].damage, _tick_of(100.0, 0.7), TOLERANCE, "Figur 20 % + Rune 50 %")


func test_a_frost_fireball_makes_the_boss_brittle_for_every_hit() -> void:
	var boss := _fake_boss()
	var glue := _glue(_boost(Element.Kind.FROST), boss)
	var filling := BossFrostGauge.MAX_FROST / _rules.boss_buildup_factor * boss.get_max_hp()

	glue.register_hit(BOSS, DamageRoll.create(filling, false), false)

	var brittle_factor := 1.0 + _rules.brittle_damage_taken_percent / 100.0
	assert_almost_eq(
		glue.boost_hit(BOSS, DamageRoll.create(10.0, false)).damage,
		10.0 * brittle_factor,
		TOLERANCE
	)
	glue.advance(_rules.brittle_duration_ms, boss.targets)
	assert_eq(glue.boost_hit(BOSS, DamageRoll.create(10.0, false)).damage, 10.0, "nach 5 s vorbei")


func test_frost_on_an_add_fills_no_bar() -> void:
	var boss := _fake_boss()
	var glue := _glue(_boost(Element.Kind.FROST), boss)

	glue.register_hit(5, DamageRoll.create(100000.0, false), false)

	assert_eq(glue.boost_hit(5, DamageRoll.create(10.0, false)).damage, 10.0)


func test_ticks_fall_away_for_vanished_and_deflecting_targets() -> void:
	var boss := _fake_boss()
	var add := CombatTarget.create(
		4, CircleHitbox.create(Vector2(100.0, 100.0), 20.0), CombatTarget.Kind.ADD
	)
	boss.targets.append(add)
	var glue := _glue(_boost(Element.Kind.FIRE), boss)
	glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)
	glue.register_hit(4, DamageRoll.create(100.0, false), false)

	boss.targets = [boss.targets[0]]
	boss.deflection_text = "Immun"
	assert_eq(glue.advance(_rules.burn_tick_ms, boss.targets).size(), 0)
	assert_null(glue.get_conditions().get_target(4), "das verschwundene Ziel ist vergessen")
	assert_true(boss.deflected_ids.has(BOSS), "der Takt fragt die Abwehr")

	boss.deflection_text = ""
	var ticks := glue.advance(_rules.burn_tick_ms, boss.targets)
	assert_eq(ticks.size(), 1, "der Boss brennt weiter")
	assert_eq(ticks[0].position, boss.get_hitbox().center - Vector2(0.0, boss.get_hitbox().radius))


func test_the_frost_bar_hangs_under_the_practice_target_and_shows_brittle() -> void:
	var target := PracticeTargetScene.instantiate() as PracticeTarget
	add_child_autofree(target)
	var glue := BossArenaConditions.create(_rules, _boost(Element.Kind.FROST), 0.0, null, target)
	var targets: Array[CombatTarget] = [
		CombatTarget.create(BOSS, target.get_hitbox(), CombatTarget.Kind.BOSS)
	]
	var bar := glue.get_frost_bar()

	assert_eq(bar.get_parent(), target)
	assert_false(bar.visible, "ohne Frost unsichtbar")
	glue.register_hit(BOSS, DamageRoll.create(5.0, false), false)
	glue.advance(16.0, targets)
	assert_true(bar.visible)
	assert_almost_eq(
		bar.get_fraction(),
		5.0 / target.config.max_hp * _rules.boss_buildup_factor / BossFrostGauge.MAX_FROST,
		TOLERANCE
	)
	glue.register_hit(BOSS, DamageRoll.create(target.config.max_hp, false), false)
	glue.advance(16.0, targets)
	assert_true(bar.visible, "spröde: Restzeit")
	assert_gt(bar.get_fraction(), 0.99)


func test_the_frost_bar_hangs_under_the_health_bar_of_the_boss() -> void:
	var arena := build_arena_with_boss()
	var boss := arena.get_boss()

	var glue := BossArenaConditions.create(_rules, _boost(Element.Kind.FROST), 0.0, boss, null)

	var bar := glue.get_frost_bar()
	assert_eq(bar.get_parent(), boss.get_health_bar())
	assert_eq(bar.get_bar_rect().size.x, boss.get_health_bar().get_bar_rect().size.x)
	assert_gt(bar.position.y, boss.get_health_bar().get_bar_rect().end.y, "darunter")


func _build_arena_with_fake_boss(multiplier: float) -> BossArena:
	var fake := FakeMultiTargetBoss.new()
	var scene := PackedScene.new()
	scene.pack(fake)
	fake.free()
	fake_cursor = FakeCursorAdapter.new()
	var arena := BossArenaScene.instantiate() as BossArena
	arena.boss_scene = scene
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	weapon_of(arena).rng = seeded(14)
	var boss := arena.get_boss() as FakeMultiTargetBoss
	boss.damage_taken_multiplier = multiplier
	boss.targets = [
		CombatTarget.create(
			BOSS, CircleHitbox.create(Vector2(900.0, 400.0), 55.0), CombatTarget.Kind.BOSS
		)
	]
	return arena


func test_burn_ticks_in_the_arena_go_through_the_factor_of_the_boss() -> void:
	var arena := _build_arena_with_fake_boss(1.5)
	var boss := arena.get_boss() as FakeMultiTargetBoss

	arena._on_effect_hit(Vector2(900.0, 400.0), DamageRoll.create(100.0, false), 1.0, BOSS)
	run_frames(arena, FRAMES_FOR_ONE_TICK, Vector2(900.0, 400.0))

	assert_almost_eq(boss.damage_by_target[BOSS], 100.0 + _tick_of(100.0), TOLERANCE)
	assert_almost_eq(arena.get_damage_dealt(), (100.0 + _tick_of(100.0)) * 1.5, TOLERANCE)
	# Der Takt erscheint erst gesammelt (Etappe 7: eine Zahl je `tick_number_interval_ms`).
	assert_eq(numbers_of(arena).get_child_count(), 1, "nur der Treffer, der Takt wird gesammelt")


func test_an_immune_boss_takes_no_burn_ticks() -> void:
	var arena := _build_arena_with_fake_boss(1.0)
	var boss := arena.get_boss() as FakeMultiTargetBoss

	arena._on_effect_hit(Vector2(900.0, 400.0), DamageRoll.create(100.0, false), 1.0, BOSS)
	boss.deflection_text = "Immun"
	run_frames(arena, FRAMES_FOR_ONE_TICK, Vector2(900.0, 400.0))

	assert_eq(boss.damage_by_target[BOSS], 100.0)
	assert_eq(numbers_of(arena).get_child_count(), 1, "kein „Immun“ je Takt")


func test_the_practice_target_burns_without_counting_the_ticks_as_hits() -> void:
	var arena := build_arena()
	var state := target_of(arena).state

	arena._on_effect_hit(Vector2(900.0, 300.0), DamageRoll.create(10.0, false), 1.0, BOSS)
	run_frames(arena, FRAMES_FOR_ONE_TICK, Vector2(900.0, 893.0))

	assert_eq(state.hit_count, 1)
	assert_eq(state.last_damage, 10.0)
	assert_almost_eq(state.total_damage, 10.0 + _tick_of(10.0), TOLERANCE)


## Ein Spiel mit einem Stab im aktiven Raster, der Fertigkeits-Rune Feuerball und dieser Rune im
## ersten Platz (über `GameState.insert_rune`, wie im Spiel).
func _start_with_staff_rune(rune_item_id: String) -> void:
	var staff_entry := GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)
	var holdings := SaveFixture.holdings_with(
		{rune_item_id: 1},
		game_content,
		ItemHoldings.create([staff_entry] as Array[GridItemEntry], [] as Array[GridItemEntry])
	)
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(&"fireball")}
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	var outcome := GameState.insert_rune(STAFF, rune_item_id, 0)
	assert_true(outcome.is_ok, outcome.message)


func test_a_socketed_lightning_rune_shocks_the_boss_in_the_arena() -> void:
	_start_with_staff_rune("rune_lightning_conversion_1")
	var arena := _build_arena_with_fake_boss(1.0)
	var boss := arena.get_boss() as FakeMultiTargetBoss
	assert_eq(weapon_of(arena).boost.element, Element.Kind.LIGHTNING)

	arena._on_effect_hit(Vector2(900.0, 400.0), DamageRoll.create(10.0, false), 1.0, BOSS)
	var before := boss.damage_by_target[BOSS]
	arena._on_effect_hit(Vector2(900.0, 400.0), DamageRoll.create(20.0, true), 1.0, BOSS)

	var bonus := 1.0 + _rules.shock_crit_damage_bonus_percent / 100.0
	assert_almost_eq(boss.damage_by_target[BOSS] - before, 20.0 * bonus, TOLERANCE)


func test_a_socketed_frost_rune_makes_the_boss_brittle_but_not_slower() -> void:
	_start_with_staff_rune("rune_frost_conversion_1")
	var arena := _build_arena_with_fake_boss(1.0)
	var boss := arena.get_boss() as FakeMultiTargetBoss
	var filling := BossFrostGauge.MAX_FROST / _rules.boss_buildup_factor * boss.get_max_hp()

	arena._on_effect_hit(Vector2(900.0, 400.0), DamageRoll.create(filling, false), 1.0, BOSS)
	var before := boss.damage_by_target[BOSS]
	arena._on_effect_hit(Vector2(900.0, 400.0), DamageRoll.create(10.0, false), 1.0, BOSS)
	arena.run_frame_with_aim(FRAME_S, Vector2(900.0, 400.0))

	var brittle_factor := 1.0 + _rules.brittle_damage_taken_percent / 100.0
	assert_almost_eq(boss.damage_by_target[BOSS] - before, 10.0 * brittle_factor, TOLERANCE)
	assert_almost_eq(boss.last_delta_ms, FRAME_S * 1000.0, TOLERANCE, "kein Verlangsamen")


func test_the_shield_of_the_deathknight_swallows_burn_ticks_too() -> void:
	fake_cursor = FakeCursorAdapter.new()
	var arena := DeathknightArenaScene.instantiate() as BossArena
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	var boss := arena.get_boss() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	boss.config = config
	boss.begin(arena.arena_config.get_boss_start_position())
	var center := boss.get_hitbox().center

	arena._on_effect_hit(center, DamageRoll.create(10.0, false), 1.0, BOSS)
	run_frames(arena, FRAMES_FOR_ONE_TICK, center)

	assert_almost_eq(arena.get_damage_dealt(), 10.0 + _tick_of(10.0), TOLERANCE, "der Takt fiel")
	assert_eq(boss.get_hp_fraction(), 1.0, "der Schild hat Treffer und Takt geschluckt")


# PRD Kettenblitz/Pulsschlag 6, Etappe 8: Die Takte des Bodens der Rune Verweilen laufen wie
# Brand-Takte: mit dem Faktor von Spröde, an der Stelle oben am Ziel, nicht an Zielen, die es nicht
# mehr gibt, und ohne selbst einen Zustand aufzulegen.
func test_ground_ticks_run_like_burn_ticks_without_laying_a_condition() -> void:
	var boss := _fake_boss()
	var glue := _glue(_boost(Element.Kind.FIRE), boss)
	var tick := BossConditions.BurnTick.new()
	tick.target_id = BOSS
	tick.damage = 10.0
	tick.lifesteal_coefficient = 0.1
	var gone := BossConditions.BurnTick.new()
	gone.target_id = 77
	gone.damage = 10.0
	var ground: Array[BossConditions.BurnTick] = [tick, gone]

	var due := glue.advance(16.0, boss.targets, ground)

	assert_eq(due.size(), 1, "nur am Ziel, das es gibt")
	assert_almost_eq(due[0].damage, 10.0, TOLERANCE)
	var hitbox := boss.get_hitbox()
	assert_eq(due[0].position, hitbox.center - Vector2(0.0, hitbox.radius))
	assert_eq(glue.advance(_rules.burn_tick_ms * 3.0, boss.targets).size(), 0, "kein Brand")
