extends GutTest

# Neu (Wunsch von Daniel, PRD_Dungeon_Skalierung 19 "spielerwählbare Flüche"): Der Spieler schaltet
# vor dem Lauf Modifikatoren zu, um ihn schwerer zu machen. Dafür steigt die Beute (nur Items, keine
# EXP). Die Faktoren der gewählten Modifikatoren werden addiert; die Wirkungen der Modifikatoren
# multiplizieren sich wie bisher.

const TOLERANCE: float = 0.0001

var _content: DungeonContent


func before_all() -> void:
	_content = load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent


func _build_drop(chance: float, minimum: int, maximum: int) -> ItemDropDef:
	var drop := ItemDropDef.new()
	drop.item_id = "raw_ore_copper"
	drop.drop_chance_percent = chance
	drop.quantity_min = minimum
	drop.quantity_max = maximum
	return drop


func _build_modifier(loot_bonus: float) -> DungeonModifierDef:
	var modifier := DungeonModifierDef.new()
	modifier.id = "test"
	modifier.label = "Test"
	var effect := PlayerModifierEffect.new()
	effect.multiply = 0.9
	modifier.effects = [effect] as Array[ModifierEffect]
	modifier.loot_bonus_percent = loot_bonus
	return modifier


func test_the_three_examples_can_be_chosen_and_give_a_loot_bonus() -> void:
	for modifier_id: String in ["long_lasers", "swarm", "fragile"]:
		var modifier := _content.get_modifier(modifier_id)

		assert_true(modifier.is_selectable, modifier_id)
		assert_gt(modifier.loot_bonus_percent, 0.0, modifier_id)
	assert_eq(_content.get_selectable_modifiers().size(), 3)


func test_a_negative_loot_bonus_is_invalid() -> void:
	var modifier := _build_modifier(-5.0)

	assert_eq(modifier.validate().size(), 1)
	assert_string_contains(modifier.validate()[0], "loot_bonus_percent")


func test_without_modifiers_the_loot_factor_is_one() -> void:
	assert_eq(ActiveModifiers.create([] as Array[DungeonModifierDef]).get_loot_multiplier(), 1.0)


func test_the_loot_bonuses_of_several_modifiers_add_up() -> void:
	var active := ActiveModifiers.create(
		[_build_modifier(25.0), _build_modifier(10.0)] as Array[DungeonModifierDef]
	)

	assert_almost_eq(active.get_loot_multiplier(), 1.35, TOLERANCE)


func test_the_chosen_modifiers_come_after_the_fixed_ones() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.modifiers = PackedStringArray(["swarm"])

	var active := _content.find_active_modifiers(dungeon, 1, PackedStringArray(["fragile"]))

	assert_eq(active.size(), 2)
	assert_eq(active[0].id, "swarm")
	assert_eq(active[1].id, "fragile")


func test_a_modifier_that_is_fixed_and_chosen_counts_once() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.modifiers = PackedStringArray(["swarm"])

	var active := _content.find_active_modifiers(dungeon, 1, PackedStringArray(["swarm", "swarm"]))

	assert_eq(active.size(), 1)


func test_unknown_and_not_selectable_ids_are_ignored() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	var locked_modifier := _content.get_modifier("swarm")
	locked_modifier.is_selectable = false

	var active := _content.find_active_modifiers(
		dungeon, 1, PackedStringArray(["swarm", "does_not_exist"])
	)
	locked_modifier.is_selectable = true

	assert_eq(active.size(), 0)


func test_an_empty_choice_gives_the_fixed_modifiers_of_the_tier() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.modifiers = PackedStringArray(["fragile"])

	var active := _content.find_active_modifiers(dungeon, 1, PackedStringArray())

	assert_eq(active.size(), 1)
	assert_eq(active[0].id, "fragile")


func test_a_factor_of_one_changes_nothing_and_uses_no_roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var control := RandomNumberGenerator.new()
	control.seed = 7
	var drops: Array[ItemDropDef] = [_build_drop(100.0, 2, 2)]

	var rolled := EnemyDrops.roll(drops, rng, 1.0)

	control.randf()
	control.randf()
	assert_eq(rolled[0].quantity, 2)
	assert_eq(rng.randi(), control.randi(), "Kein zusätzlicher Wurf")


func test_the_whole_part_of_the_factor_is_certain() -> void:
	assert_eq(EnemyDrops.scale_quantity(2, 2.0, 0.99), 4)
	assert_eq(EnemyDrops.scale_quantity(3, 1.0, 0.0), 3)


func test_the_fraction_of_the_factor_is_a_chance_for_one_more() -> void:
	# 1 x 1,25 = 1,25: bei einem Wurf unter 0,25 fällt 2, sonst 1.
	assert_eq(EnemyDrops.scale_quantity(1, 1.25, 0.1), 2)
	assert_eq(EnemyDrops.scale_quantity(1, 1.25, 0.25), 1)
	assert_eq(EnemyDrops.scale_quantity(1, 1.25, 0.9), 1)


func test_over_many_drops_the_average_matches_the_factor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var drops: Array[ItemDropDef] = [_build_drop(100.0, 1, 1)]
	var total := 0

	for _drop_index in 4000:
		total += EnemyDrops.roll(drops, rng, 1.25)[0].quantity

	assert_almost_eq(float(total) / 4000.0, 1.25, 0.03)
