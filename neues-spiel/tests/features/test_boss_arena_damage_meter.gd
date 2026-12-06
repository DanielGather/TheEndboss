extends ArenaEncounterTestCase

# Neu (PRD Damage-Meter, Etappe 4): Im Boss-Kampf zählt das Damage-Meter
# (`BossEncounter.damage_meter`) jeden Treffer, gemessen am getroffenen Ziel (`BossDamageRecorder`):
# effektiv = verlorenes Leben plus geschluckter Schild (E4, E12), der Rest Overkill. Am Boss, an
# Kettengliedern, am Käfig, an Schildträgern und am Übungsziel (E13); abgewehrte Treffer zählen
# nicht. Brand-Takte stehen unter dem Zauber, der den Brand gelegt hat. Rein beobachtend:
# `get_damage_dealt` (und damit Lebensraub und `account_stats`) bleibt, wie er war.
#
# Zahlen: Deathknight mit den Werten der ersten Version (100 Leben, Schild 50, Erneuerung bei 75 %,
# 50 % und 25 % des Lebens, voll), Übungsziel mit 100 Leben.

const DeathknightArenaScene = preload("res://src/features/boss_arena/deathknight_arena.tscn")
const SOUL_SHEPHERD_ARENA_PATH: String = "res://src/features/boss_arena/soul_shepherd_arena.tscn"
const ARENA_PATHS: Array[String] = [
	"res://src/features/boss_arena/boss_arena.tscn",
	"res://src/features/boss_arena/deathknight_arena.tscn",
	"res://src/features/boss_arena/soul_shepherd_arena.tscn",
	"res://src/features/boss_arena/archivist_arena.tscn",
]
const HIT_POINT: Vector2 = Vector2(900.0, 300.0)
const FAR_PLAYER: Vector2 = Vector2(120.0, 120.0)
const ADD_ID: int = 7
const STEP_MS: float = 100.0
const MAX_STEPS: int = 200
const TOLERANCE: float = 0.001


func _meter(arena: BossArena) -> DamageMeterTally:
	return arena.get_encounter().damage_meter


func _row(arena: BossArena, owner_id: StringName) -> DamageMeterRow:
	for row in _meter(arena).get_rows(1000.0):
		if row.owner_id == owner_id:
			return row
	return null


func _part(arena: BossArena, owner_id: StringName, part_id: StringName) -> DamageMeterRow:
	for row in _meter(arena).get_parts(owner_id, 1000.0):
		if row.part_id == part_id:
			return row
	return null


func _roll(damage: float, owner_id: StringName = DamageMeterSource.OWNER_FIREBALL) -> DamageRoll:
	var roll := DamageRoll.create(damage, false)
	roll.meter_source = DamageMeterSource.create(owner_id, DamageMeterSource.PART_DIRECT)
	return roll


## Ein Treffer wie ein Effekt-Treffer des Zaubers (Abwehr, Zustände, Schaden, Zahl), ohne
## Lebensraub.
func _hit(
	arena: BossArena, roll: DamageRoll, target_id: int = BossCharacter.BOSS_TARGET_ID
) -> void:
	arena._on_effect_hit(HIT_POINT, roll, 0.0, target_id)


func _first_target(boss: BossCharacter, kind: CombatTarget.Kind) -> CombatTarget:
	for target in boss.get_targets():
		if target.kind == kind:
			return target
	return null


func _far_player() -> CircleHitbox:
	return CircleHitbox.create(FAR_PLAYER, 18.0)


# --- Anlegen ---


func test_every_arena_scene_has_the_meter_config() -> void:
	for path in ARENA_PATHS:
		var arena := (load(path) as PackedScene).instantiate() as BossArena

		assert_not_null(arena.damage_meter_config, path)
		arena.free()


func test_the_fight_has_a_meter_that_also_counts_the_healing() -> void:
	var arena := build_arena_with_boss()

	assert_not_null(_meter(arena))
	assert_same(arena.get_player_vitals().damage_meter, _meter(arena))


# --- Echter Zauber ---


func test_a_real_fireball_counts_in_its_row_with_nothing_unattributed() -> void:
	var arena := build_arena_with_boss()
	var boss := arena.get_boss() as WarlockBoss

	hit_the_boss_once(arena)

	var life_lost := boss.get_max_hp() - boss.get_state().get_hp()
	assert_gt(life_lost, 0.0)
	assert_almost_eq(_meter(arena).get_total_effective(), life_lost, TOLERANCE)
	assert_almost_eq(arena.get_damage_dealt(), life_lost, TOLERANCE, "der Schaden bleibt gleich")
	assert_eq(
		_part(arena, DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_DIRECT).hit_count, 1
	)
	assert_null(_row(arena, DamageMeterSource.OWNER_OTHER), "nichts unter Sonstiges")


func test_burn_ticks_count_under_the_spell_that_lit_the_fire() -> void:
	var arena := build_arena_with_boss()
	var boss := arena.get_boss() as WarlockBoss

	_hit(arena, _roll(50.0))
	run_frames(arena, 120, AIM)

	var burn := _part(arena, DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_BURN)
	assert_not_null(burn, "der Brand steht unter dem Feuerball")
	if burn == null:
		return
	assert_gt(burn.tick_count, 0)
	assert_eq(burn.hit_count, 0, "Takte sind keine Treffer")
	var life_lost := boss.get_max_hp() - boss.get_state().get_hp()
	assert_almost_eq(_meter(arena).get_total_effective(), life_lost, TOLERANCE)
	assert_almost_eq(arena.get_damage_dealt(), life_lost, TOLERANCE)
	assert_null(_row(arena, DamageMeterSource.OWNER_OTHER))


# --- Übungsziel (E13) ---


func test_the_practice_target_counts_with_its_kill_and_overkill() -> void:
	var arena := build_arena()
	for hit_index in 4:
		_hit(arena, _roll(30.0), BossArena.PRACTICE_TARGET_ID)

	assert_almost_eq(_meter(arena).get_total_effective(), 100.0, TOLERANCE, "30 + 30 + 30 + 10")
	assert_almost_eq(_meter(arena).get_total_overkill(), 20.0, TOLERANCE)
	assert_eq(_meter(arena).get_kill_count(), 1)
	assert_eq(_row(arena, DamageMeterSource.OWNER_FIREBALL).hit_count, 4)
	assert_eq(arena.get_damage_dealt(), 120.0, "der Schaden zählt weiter mit dem Überlauf")


# --- Abwehr und mehrere Ziele ---


func _build_arena_with_fake_boss() -> BossArena:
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
	var boss := arena.get_boss() as FakeMultiTargetBoss
	boss.targets = [
		CombatTarget.create(
			BossCharacter.BOSS_TARGET_ID,
			CircleHitbox.create(Vector2(900.0, 300.0), 55.0),
			CombatTarget.Kind.BOSS
		),
		CombatTarget.create(
			ADD_ID, CircleHitbox.create(Vector2(600.0, 300.0), 30.0), CombatTarget.Kind.ADD
		),
	]
	boss.life_by_target = {BossCharacter.BOSS_TARGET_ID: 100.0, ADD_ID: 20.0}
	return arena


func test_a_deflected_hit_counts_nothing() -> void:
	var arena := _build_arena_with_fake_boss()
	(arena.get_boss() as FakeMultiTargetBoss).deflection_text = "Immun"

	_hit(arena, _roll(30.0))

	assert_eq(_meter(arena).get_total_effective(), 0.0)
	assert_eq(_meter(arena).get_rows(1000.0).size(), 0)


func test_hits_on_several_targets_count_exactly_the_life_they_lost() -> void:
	var arena := _build_arena_with_fake_boss()
	var boss := arena.get_boss() as FakeMultiTargetBoss

	_hit(arena, _roll(30.0))
	_hit(arena, _roll(50.0, DamageMeterSource.OWNER_CHAIN_LIGHTNING), ADD_ID)

	var lost := (100.0 - boss.life_by_target[BossCharacter.BOSS_TARGET_ID]) + 20.0
	assert_almost_eq(_meter(arena).get_total_effective(), lost, TOLERANCE, "30 + 20")
	assert_almost_eq(_meter(arena).get_total_overkill(), 30.0, TOLERANCE, "das Add hatte nur 20")
	assert_almost_eq(
		_row(arena, DamageMeterSource.OWNER_CHAIN_LIGHTNING).total_effective, 20.0, TOLERANCE
	)
	assert_eq(arena.get_damage_dealt(), 80.0, "der Schaden bleibt gleich")


# --- Deathknight: Schild und Kette ---


## Der Deathknight steht still und greift nicht an; `with_grip`: nur der Todesgriff wirkt.
func _build_deathknight_arena(with_grip: bool = false) -> BossArena:
	fake_cursor = FakeCursorAdapter.new()
	var arena := DeathknightArenaScene.instantiate() as BossArena
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	var boss := arena.get_boss() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	DeathknightFixture.make_still(config)
	if with_grip:
		config.death_grip = DeathGripConfig.new()
	boss.config = config
	boss.begin(arena.arena_config.get_boss_start_position())
	return arena


func test_the_shield_and_the_life_of_the_deathknight_count_even_when_the_shield_returns() -> void:
	var arena := _build_deathknight_arena()
	var state := (arena.get_boss() as DeathknightBoss).get_state()

	_hit(arena, _roll(30.0))
	_hit(arena, _roll(70.0))
	assert_eq(state.get_hp(), 50.0, "Schild 20 geschluckt, 50 Leben verloren")
	assert_eq(state.get_shield().get_value(), 50.0, "bei 50 % kam das Schild wieder")
	assert_almost_eq(_meter(arena).get_total_effective(), 100.0, TOLERANCE, "30 + 20 + 50")
	_hit(arena, _roll(200.0))

	assert_almost_eq(
		_meter(arena).get_total_effective(), 200.0, TOLERANCE, "dazu 50 Schild, 50 Leben"
	)
	assert_almost_eq(_meter(arena).get_total_overkill(), 100.0, TOLERANCE)
	assert_eq(_meter(arena).get_kill_count(), 1)
	assert_eq(arena.get_damage_dealt(), 300.0, "der Schaden bleibt gleich")


func test_a_full_shield_that_breaks_and_returns_in_the_same_hit_still_counts() -> void:
	var arena := _build_deathknight_arena()
	var state := (arena.get_boss() as DeathknightBoss).get_state()

	_hit(arena, _roll(80.0))

	assert_eq(state.get_hp(), 70.0, "50 vom Schild, 30 vom Leben")
	assert_eq(state.get_shield().get_value(), 50.0, "unter 75 % kam das Schild voll wieder")
	assert_almost_eq(_meter(arena).get_total_effective(), 80.0, TOLERANCE)
	assert_almost_eq(_meter(arena).get_total_overkill(), 0.0, TOLERANCE)


func test_a_chain_of_the_death_grip_counts_its_life_until_it_breaks() -> void:
	var arena := _build_deathknight_arena(true)
	var boss := arena.get_boss() as DeathknightBoss
	_hit(arena, _roll(80.0))
	var chain: CombatTarget = null
	for step in MAX_STEPS:
		boss.advance(STEP_MS, _far_player(), ARENA_SIZE)
		chain = _first_target(boss, CombatTarget.Kind.CHAIN)
		if chain != null:
			break
	assert_not_null(chain, "die Kette des Todesgriffs hängt")
	if chain == null:
		return
	var chain_life := boss.get_state().get_death_grip().get_chains()[0].hp
	var effective_before := _meter(arena).get_total_effective()

	_hit(arena, _roll(chain_life + 25.0, DamageMeterSource.OWNER_PULSE), chain.target_id)

	var pulse := _row(arena, DamageMeterSource.OWNER_PULSE)
	assert_almost_eq(pulse.total_effective, chain_life, TOLERANCE)
	assert_almost_eq(pulse.overkill, 25.0, TOLERANCE)
	assert_eq(pulse.kill_count, 0, "eine Kette ist kein Kill")
	assert_almost_eq(_meter(arena).get_total_effective(), effective_before + chain_life, TOLERANCE)


# --- Seelenhirte: Käfig und Schildträger ---


func _build_soul_shepherd_arena(gameplay: SoulShepherdGameplayConfig) -> BossArena:
	fake_cursor = FakeCursorAdapter.new()
	var arena := (load(SOUL_SHEPHERD_ARENA_PATH) as PackedScene).instantiate() as BossArena
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	var boss := arena.get_boss() as SoulShepherdBoss
	boss.gameplay_config = gameplay
	boss.begin(SoulShepherdFixture.START)
	# Phase 2 (ohne Ernte ab 70 % des Lebens): Käfig und Schildträger kommen.
	boss.take_damage(boss.get_max_hp() * 0.31)
	return arena


## Schritte des Bosses mit der Figur an `FAR_PLAYER`, bis ein Ziel dieser Art da ist.
func _wait_for(boss: SoulShepherdBoss, kind: CombatTarget.Kind) -> CombatTarget:
	for step in MAX_STEPS:
		boss.advance(STEP_MS, _far_player(), ARENA_SIZE)
		var target := _first_target(boss, kind)
		if target != null:
			return target
	return null


func test_the_cage_counts_its_life_and_nothing_after_it_broke() -> void:
	var arena := _build_soul_shepherd_arena(SoulShepherdFixture.cage_gameplay_config())
	var boss := arena.get_boss() as SoulShepherdBoss
	var cage_target := _wait_for(boss, CombatTarget.Kind.CAGE)
	assert_not_null(cage_target, "der Käfig steht")
	if cage_target == null:
		return
	var cage_life := boss.get_state().get_bone_cage().get_cage().hp

	_hit(arena, _roll(cage_life + 40.0), cage_target.target_id)
	_hit(arena, _roll(10.0), cage_target.target_id)

	assert_almost_eq(_meter(arena).get_total_effective(), cage_life, TOLERANCE)
	assert_almost_eq(_meter(arena).get_total_overkill(), 40.0, TOLERANCE)
	assert_eq(_meter(arena).get_kill_count(), 0, "der Käfig ist keine Kreatur")
	assert_eq(
		_row(arena, DamageMeterSource.OWNER_FIREBALL).hit_count,
		1,
		"der zerbrochene Käfig zählt nicht"
	)


func test_a_shield_bearer_counts_its_life_and_its_kill() -> void:
	var arena := _build_soul_shepherd_arena(SoulShepherdFixture.bearer_gameplay_config())
	var boss := arena.get_boss() as SoulShepherdBoss
	var bearer_target := _wait_for(boss, CombatTarget.Kind.ADD)
	assert_not_null(bearer_target, "ein Schildträger ist da")
	if bearer_target == null:
		return
	var bearer_life := boss.get_state().get_target_life(
		bearer_target.target_id, BossCharacter.BOSS_TARGET_ID
	)
	assert_gt(bearer_life, 0.0)

	_hit(
		arena, _roll(bearer_life + 5.0, DamageMeterSource.OWNER_RUNE_MINE), bearer_target.target_id
	)

	var mines := _row(arena, DamageMeterSource.OWNER_RUNE_MINE)
	assert_almost_eq(mines.total_effective, bearer_life, TOLERANCE)
	assert_almost_eq(mines.overkill, 5.0, TOLERANCE)
	assert_eq(mines.kill_count, 1)
