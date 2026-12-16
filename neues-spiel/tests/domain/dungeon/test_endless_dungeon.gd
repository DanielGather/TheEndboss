extends GutTest

# Neu (PRD_Dungeon_Skalierung 9 und 10): Ein Endlos-Dungeon (nur der Tod beendet den Lauf) wird
# automatisch immer schwieriger: Die Skalierung über die Zeit gilt wie global eingestellt, auch wenn
# der Dungeon sie abschaltet, und die Druckphase ist an. Eine Stufe gilt dort als geschafft, wenn
# `endless_clear_at_sec` erreicht ist.

const TOLERANCE: float = 0.001

var _content: DungeonContent
var _resolver: DungeonValueResolver


func before_all() -> void:
	_content = load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent


func before_each() -> void:
	_resolver = _content.create_resolver()


func _endless_dungeon() -> DungeonDef:
	var dungeon := DungeonConfigFixture.build_dungeon("endless")
	dungeon.end_condition = PlayerDeathEndCondition.new()
	return dungeon


## Die Overrides der Krypta auf Stufe 1: keine Zeitskalierung von Leben, Schaden und Tempo.
func _switch_time_scaling_off(dungeon: DungeonDef) -> void:
	var crypt := load("res://src/config/dungeon/dungeons/crypt.tres") as DungeonDef
	dungeon.scaling = crypt.scaling
	dungeon.tier_overrides = crypt.tier_overrides


func test_only_the_death_condition_makes_a_dungeon_endless() -> void:
	assert_true(_endless_dungeon().is_endless())
	assert_false(DungeonConfigFixture.build_dungeon().is_endless(), "alle besiegen")
	var timer_dungeon := DungeonConfigFixture.build_dungeon()
	timer_dungeon.end_condition = SurvivalTimerEndCondition.new()
	assert_false(timer_dungeon.is_endless())


func test_an_endless_dungeon_scales_with_time_even_if_it_switches_it_off() -> void:
	var dungeon := _endless_dungeon()
	_switch_time_scaling_off(dungeon)
	var skeleton := _content.get_enemy("skeleton_melee")

	var resolved := _resolver.resolve(dungeon, skeleton, 1)

	assert_almost_eq(resolved.scaling.hp.get_minute_multiplier(5.0), 2.25, TOLERANCE)
	assert_almost_eq(resolved.scaling.damage.get_minute_multiplier(5.0), 1.2, TOLERANCE)
	assert_eq(resolved.get_origin("scaling.hp.per_minute"), ResolvedValues.Origin.GLOBAL)


func test_a_normal_dungeon_keeps_its_switched_off_time_scaling() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon("normal")
	_switch_time_scaling_off(dungeon)

	var resolved := _resolver.resolve(dungeon, _content.get_enemy("skeleton_melee"), 1)

	assert_eq(resolved.scaling.hp.get_minute_multiplier(5.0), 1.0)


func test_the_global_flag_can_switch_the_automatic_scaling_off() -> void:
	var dungeon := _endless_dungeon()
	_switch_time_scaling_off(dungeon)
	var scaling := _content.scaling.duplicate_deep() as EnemyScalingConfig
	scaling.time_scaling_always_in_endless = false
	var resolver := DungeonValueResolver.create(
		scaling, _content.director, _content.elite, _content.recommended_power, _content.overtime
	)

	var resolved := resolver.resolve(dungeon, _content.get_enemy("skeleton_melee"), 1)

	assert_eq(resolved.scaling.hp.get_minute_multiplier(5.0), 1.0)


func test_an_endless_dungeon_gets_the_overtime_automatically() -> void:
	var resolved := _resolver.resolve(_endless_dungeon(), null, 1)

	assert_true(resolved.overtime.enabled)
	assert_false(_content.overtime.enabled, "die globale Config bleibt ausgeschaltet")
	assert_false(_resolver.resolve(DungeonConfigFixture.build_dungeon(), null, 1).overtime.enabled)


func test_the_global_flag_can_switch_the_automatic_overtime_off() -> void:
	var overtime := _content.overtime.duplicate_deep() as OvertimeConfig
	overtime.enabled_in_endless_dungeons = false
	var resolver := DungeonValueResolver.create(
		_content.scaling, _content.director, _content.elite, _content.recommended_power, overtime
	)

	assert_false(resolver.resolve(_endless_dungeon(), null, 1).overtime.enabled)


func test_enemies_of_an_endless_run_get_stronger_with_every_minute_and_in_the_overtime() -> void:
	var dungeon := _endless_dungeon()
	_switch_time_scaling_off(dungeon)
	var run_scaling := RunEnemyScaling.create(_resolver, dungeon, _content.enemies, 1)
	var base_hp := _content.get_enemy("skeleton_melee").hp

	var start := run_scaling.scale("skeleton_melee", 0.0)
	var five_minutes := run_scaling.scale("skeleton_melee", 300.0)
	var in_overtime := run_scaling.scale("skeleton_melee", 660.0)

	assert_eq(start.hp, base_hp)
	assert_almost_eq(five_minutes.hp, base_hp * 2.25, TOLERANCE)
	# Minute 11: +275 % durch die Zeit, eine Minute Druckphase (x1,6).
	assert_almost_eq(in_overtime.hp, base_hp * (1.0 + 0.25 * 11.0) * 1.6, 0.01)


func test_an_endless_stage_is_cleared_after_the_clear_time_even_if_the_run_ends_by_death() -> void:
	var dungeon := _endless_dungeon()

	assert_false(dungeon.is_run_cleared(false, 299.0))
	assert_true(dungeon.is_run_cleared(false, 300.0))
	dungeon.endless_clear_at_sec = 120.0
	assert_true(dungeon.is_run_cleared(false, 121.0))


func test_a_normal_dungeon_is_cleared_only_by_its_end_condition() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()

	assert_false(dungeon.is_run_cleared(false, 100000.0))
	assert_true(dungeon.is_run_cleared(true, 10.0))


func test_the_clear_time_must_be_positive() -> void:
	var dungeon := _endless_dungeon()
	dungeon.endless_clear_at_sec = 0.0

	assert_string_contains(" ".join(dungeon.validate()), "endless_clear_at_sec")
