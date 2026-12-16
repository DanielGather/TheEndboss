extends GutTest

# Neu (PRD_Dungeon_Skalierung 9 und Akzeptanzkriterium 19): Die Druckphase beginnt zum
# eingestellten Zeitpunkt und erhöht Leben und Schaden neuer Gegner und die Credits nach ihren
# Kurven (Eingabe: Minuten seit Beginn); davor und im ausgeschalteten Zustand ändert sie nichts.

const TOLERANCE: float = 0.001

var _content: DungeonContent
var _overtime: OvertimeConfig


func before_all() -> void:
	_content = load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent


func before_each() -> void:
	_overtime = _content.overtime.duplicate_deep() as OvertimeConfig
	_overtime.enabled = true
	_overtime.start_at_sec = 600.0


func test_the_global_overtime_is_off_and_has_the_values_of_the_prd() -> void:
	var global := _content.overtime

	assert_false(global.enabled)
	assert_eq(global.start_at_sec, 600.0)
	assert_eq(global.banner_text, "Die Dunkelheit erwacht …")
	assert_eq(global.validate(), [] as Array[String])
	assert_almost_eq(global.hp.evaluate(1.0), 1.6, TOLERANCE)
	assert_almost_eq(global.damage.evaluate(1.0), 1.35, TOLERANCE)
	assert_almost_eq(global.credits.evaluate(1.0), 1.3, TOLERANCE)


func test_nothing_changes_before_the_start() -> void:
	assert_false(_overtime.is_active(599.0))
	assert_eq(_overtime.get_hp_multiplier(599.0), 1.0)
	assert_eq(_overtime.get_damage_multiplier(0.0), 1.0)
	assert_eq(_overtime.get_credits_multiplier(300.0), 1.0)


func test_at_the_start_the_multipliers_are_one_and_then_grow_per_minute_since_the_start() -> void:
	assert_true(_overtime.is_active(600.0))
	assert_almost_eq(_overtime.get_hp_multiplier(600.0), 1.0, TOLERANCE)
	assert_almost_eq(_overtime.get_hp_multiplier(660.0), 1.6, TOLERANCE, "eine Minute danach")
	assert_almost_eq(_overtime.get_hp_multiplier(720.0), 1.6 * 1.6, TOLERANCE)
	assert_almost_eq(_overtime.get_damage_multiplier(780.0), pow(1.35, 3.0), TOLERANCE)
	assert_almost_eq(_overtime.get_credits_multiplier(630.0), pow(1.3, 0.5), TOLERANCE)


func test_a_disabled_overtime_never_changes_anything() -> void:
	_overtime.enabled = false

	assert_false(_overtime.is_active(5000.0))
	assert_eq(_overtime.get_hp_multiplier(5000.0), 1.0)


func test_enemies_spawned_in_the_overtime_are_stronger_and_earlier_ones_are_not() -> void:
	var content := _content
	var dungeon := DungeonConfigFixture.build_dungeon()
	var values := _overtime
	var overtime_override := OvertimeOverride.new()
	overtime_override.values = values
	overtime_override.overridden_fields = PackedStringArray(["enabled", "start_at_sec"])
	dungeon.overtime = overtime_override
	var run_scaling := RunEnemyScaling.create(
		content.create_resolver(), dungeon, content.enemies, 1
	)
	var base_def := content.get_enemy("skeleton_melee") as MeleeEnemyDef

	var before := run_scaling.scale("skeleton_melee", 0.0) as MeleeEnemyDef
	var during := run_scaling.scale("skeleton_melee", 660.0) as MeleeEnemyDef

	assert_eq(before.hp, base_def.hp)
	# Zeit-Kurve der globalen Skalierung (+25 % je Minute, 11 Minuten) mal Druckphase (x1,6).
	assert_almost_eq(during.hp, base_def.hp * (1.0 + 0.25 * 11.0) * 1.6, 0.01)
	assert_almost_eq(
		during.contact_damage, base_def.contact_damage * (1.0 + 0.04 * 11.0) * 1.35, 0.01
	)
	assert_eq(before.hp, base_def.hp, "ein früher gespawnter Gegner bleibt, wie er war")


func test_the_director_gets_more_credits_in_the_overtime() -> void:
	var director := DirectorFixture.build_director()
	director.max_banked_credits = 100000.0
	director.max_spawns_per_tick = 100000
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]
	var plain := DirectorRun.create(
		director, DirectorFixture.build_no_elites(), entries, PackedFloat64Array([1.0]), 1
	)
	var pressured := DirectorRun.create(
		director,
		DirectorFixture.build_no_elites(),
		entries,
		PackedFloat64Array([1.0]),
		1,
		null,
		_overtime
	)
	var rng := DirectorFixture.seeded(1)

	var plain_count := plain.advance(660.0, 10000.0, {}, 0, 1000000, rng).get_total_count()
	var pressured_count := pressured.advance(660.0, 10000.0, {}, 0, 1000000, rng).get_total_count()

	assert_eq(plain_count, 10)
	assert_gt(
		pressured_count,
		plain_count,
		"1,3 Credits statt 1 je Sekunde in der ersten Minute der Phase"
	)


func test_the_dungeon_can_turn_the_overtime_on_by_an_override() -> void:
	var content := _content
	var dungeon := DungeonConfigFixture.build_dungeon()
	var overtime_override := OvertimeOverride.new()
	overtime_override.values = _overtime
	overtime_override.overridden_fields = PackedStringArray(["enabled", "start_at_sec"])
	dungeon.overtime = overtime_override
	assert_eq(dungeon.validate(), [] as Array[String])

	var resolved := content.create_resolver().resolve(dungeon, null, 1)

	assert_true(resolved.overtime.enabled)
	assert_eq(resolved.get_origin("overtime.enabled"), ResolvedValues.Origin.DUNGEON)
	assert_eq(resolved.overtime.banner_text, "Die Dunkelheit erwacht …", "der Rest bleibt global")
	assert_false(content.overtime.enabled, "die globale Config bleibt ausgeschaltet")


func test_the_config_checks_its_values() -> void:
	_overtime.start_at_sec = -1.0
	_overtime.banner_text = " "
	_overtime.hp = null
	var problems := " ".join(_overtime.validate())

	for expected_part: String in ["start_at_sec", "banner_text", "hp fehlt"]:
		assert_string_contains(problems, expected_part)
