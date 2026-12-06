extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 10.1, 16 und 17.16): Die Gewichtung der Ausrüstung im Dungeon.
# Basiswerte zählen voll, nur der Ausrüstungsanteil wird gewichtet, Minimum und Maximum des Werts
# gelten danach, und der gespeicherte Charakter bleibt unverändert. Der Helm der Tests würfelt
# 9 Leben und 0,04 Lebensregeneration (`SaveFixture.hat_values`).

const TOLERANCE: float = 0.0001

var _content: GameContent
var _base: FinalStats
var _geared: FinalStats
var _weights: DungeonStatWeights


func before_each() -> void:
	_content = SaveFixture.load_content()
	_base = CharacterStats.compute_final_stats([], {}, _content)
	var geared_item: Array[GridItemEntry] = [GridItemEntry.create("hat", "gear_head", 0, 0, 0)]
	_geared = _with_hat(geared_item)
	_weights = DungeonStatWeights.new()


## Die Endwerte mit diesem Raster; der Helm "hat" trägt `SaveFixture.hat_values`.
func _with_hat(grid: Array[GridItemEntry], percent: StatBlock = null) -> FinalStats:
	return CharacterStats.compute_final_stats(
		grid,
		{},
		_content,
		{},
		null,
		percent,
		{},
		{},
		0,
		null,
		SaveFixture.gear_store({"hat": SaveFixture.hat_values()})
	)


func _apply() -> FinalStats:
	return DungeonStatCalc.apply_weights(_base, _geared, _weights, _content.character_config)


func test_a_weight_of_one_keeps_the_full_value_with_equipment() -> void:
	for definition in Stats.get_definitions():
		_weights.set(Stats.get_key_name(definition.key).to_lower(), 1.0)

	var dungeon := _apply()

	for definition in Stats.get_definitions():
		var stat_name := Stats.get_key_name(definition.key)
		assert_almost_eq(
			dungeon.get_breakdown(definition.key).total,
			_geared.get_breakdown(definition.key).total,
			TOLERANCE,
			stat_name
		)


func test_a_weight_of_zero_leaves_only_the_base_value() -> void:
	for definition in Stats.get_definitions():
		_weights.set(Stats.get_key_name(definition.key).to_lower(), 0.0)

	var dungeon := _apply()

	for definition in Stats.get_definitions():
		assert_almost_eq(
			dungeon.get_breakdown(definition.key).total,
			_base.get_breakdown(definition.key).total,
			TOLERANCE
		)


func test_half_weight_counts_half_of_the_equipment_bonus() -> void:
	_weights.max_hp = 0.5
	var bonus := _geared.max_hp.total - _base.max_hp.total
	assert_almost_eq(bonus, 9.0, TOLERANCE, "der Helm gibt 9 Leben")

	var dungeon := _apply()

	assert_almost_eq(dungeon.max_hp.total, _base.max_hp.total + bonus * 0.5, TOLERANCE)


func test_a_percent_malus_always_counts_fully() -> void:
	# Glaskanone (15.11.2026): -40 % Leben wirken auch bei halbem Gewicht voll.
	_weights.max_hp = 0.5
	var bonus := _geared.max_hp.total - _base.max_hp.total
	var hat: Array[GridItemEntry] = [GridItemEntry.create("hat", "gear_head", 0, 0, 0)]
	var percent := StatBlock.new()
	percent.set_value(Stats.StatKey.MAX_HP, -0.4)
	var glass := _with_hat(hat, percent)

	var dungeon := DungeonStatCalc.apply_weights(_base, glass, _weights, _content.character_config)

	assert_almost_eq(dungeon.max_hp.total, (_base.max_hp.total + bonus * 0.5) * 0.6, TOLERANCE)
	assert_almost_eq(dungeon.max_hp.percent_bonus, -0.4, TOLERANCE)


func test_the_base_values_always_count_fully() -> void:
	for definition in Stats.get_definitions():
		_weights.set(Stats.get_key_name(definition.key).to_lower(), 0.0)

	var dungeon := _apply()

	assert_eq(dungeon.max_hp.base, _base.max_hp.base)
	assert_eq(dungeon.attack_damage.total, _base.attack_damage.total)


func test_the_maximum_of_the_value_still_applies() -> void:
	var capped_config := _content.character_config.duplicate_deep() as CharacterConfig
	capped_config.max_hp.max_value = _base.max_hp.total + 1.0
	_weights.max_hp = 1.0

	var dungeon := DungeonStatCalc.apply_weights(_base, _geared, _weights, capped_config)

	assert_almost_eq(dungeon.max_hp.total, _base.max_hp.total + 1.0, TOLERANCE)


func test_the_equipment_bonus_of_the_breakdown_is_weighted() -> void:
	_weights.max_hp = 0.5

	var dungeon := _apply()

	assert_almost_eq(dungeon.max_hp.flat_bonus, _geared.max_hp.flat_bonus * 0.5, TOLERANCE)


func test_the_inputs_stay_unchanged() -> void:
	var geared_total := _geared.max_hp.total
	_weights.max_hp = 0.0

	_apply()

	assert_eq(_geared.max_hp.total, geared_total)


func test_compute_dungeon_stats_uses_the_weights_of_the_content_and_the_base_without_equipment(
) -> void:
	_content.dungeon = _content.dungeon.duplicate() as DungeonContent
	_content.dungeon.stat_weights = DungeonStatWeights.new()
	_content.dungeon.stat_weights.max_hp = 0.5
	var bonus := _geared.max_hp.total - _base.max_hp.total

	var dungeon := DungeonStatCalc.compute_dungeon_stats(_geared, _content)

	assert_almost_eq(dungeon.max_hp.total, _base.max_hp.total + bonus * 0.5, TOLERANCE)


func test_the_real_weights_are_the_values_of_the_prd_and_valid() -> void:
	var real := load("res://src/config/dungeon/dungeon_stat_weights.tres") as DungeonStatWeights

	assert_eq(real.validate(), [] as Array[String])
	assert_eq(real.get_weight(Stats.StatKey.MAX_HP), 1.0)
	assert_eq(real.get_weight(Stats.StatKey.HP_REGEN), 0.5)
	assert_eq(real.get_weight(Stats.StatKey.ATTACK_DAMAGE), 1.0)
	assert_eq(real.get_weight(Stats.StatKey.MOVE_SPEED), 0.5)
	assert_eq(real.get_weight(Stats.StatKey.CRIT_CHANCE), 1.0)
	assert_eq(real.get_weight(Stats.StatKey.CRIT_DAMAGE), 1.0)
	assert_eq(real.get_weight(Stats.StatKey.LIFESTEAL), 0.5)
	assert_eq(real.get_weight(Stats.StatKey.COOLDOWN_REDUCTION), 0.5)


func test_a_weight_outside_zero_to_one_is_rejected() -> void:
	_weights.lifesteal = 1.5

	assert_string_contains(" ".join(_weights.validate()), "LIFESTEAL")
