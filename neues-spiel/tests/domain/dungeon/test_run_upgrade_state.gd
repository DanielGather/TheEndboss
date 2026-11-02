extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 5): Der Stand der Upgrades eines Laufs: Stufen, aktive Fähigkeiten,
# Tags, legendäre Wahlen und was eine Verschmelzung ersetzt.


func test_a_new_state_has_only_the_fireball_and_its_tags() -> void:
	var state := UpgradeRollFixture.state_for([] as Array[AbilityUpgradeOption])

	assert_eq(state.get_active_ability_count(), 1)
	assert_true(state.is_ability_active(DungeonAbility.Id.FIREBALL))
	assert_eq(state.get_active_tags(), UpgradeRollFixture.P | UpgradeRollFixture.F)
	assert_eq(state.pity_counter, 0)


func test_every_pick_raises_the_stack_and_is_remembered_in_order() -> void:
	var damage := UpgradeRollFixture.option("damage")
	var cooldown := UpgradeRollFixture.option("cooldown")
	var state := UpgradeRollFixture.state_for([damage, cooldown] as Array[AbilityUpgradeOption])

	state.apply(damage)
	state.apply(cooldown)
	state.apply(damage)

	assert_eq(state.get_stacks("damage"), 2)
	assert_eq(state.get_stacks("cooldown"), 1)
	assert_eq(state.get_chosen_ids(), ["damage", "cooldown", "damage"] as Array[String])
	assert_eq(state.get_pick_counts(), {"damage": 2, "cooldown": 1} as Dictionary[String, int])


func test_a_maxed_option_is_recognised_and_an_unlimited_one_never_is() -> void:
	var capped := UpgradeRollFixture.option("capped", UpgradeRarity.Rarity.COMMON, 2)
	var unlimited := UpgradeRollFixture.option("unlimited")
	var state := UpgradeRollFixture.state_for([capped, unlimited] as Array[AbilityUpgradeOption])

	state.apply(capped)
	assert_false(state.is_maxed("capped"))
	state.apply(capped)
	state.apply(unlimited)
	state.apply(unlimited)
	state.apply(unlimited)

	assert_true(state.is_maxed("capped"))
	assert_false(state.is_maxed("unlimited"))


func test_unlocking_an_ability_makes_it_active_and_adds_its_tags() -> void:
	var cloak := UpgradeRollFixture.unlock_option(
		"flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	)
	var state := UpgradeRollFixture.state_for([cloak] as Array[AbilityUpgradeOption])

	state.apply(cloak)

	assert_eq(state.get_active_ability_count(), 2)
	assert_true(state.is_ability_active(DungeonAbility.Id.FLAME_CLOAK))
	assert_ne(state.get_active_tags() & UpgradeRollFixture.U, 0, "Aura kommt dazu")


func test_legendary_picks_are_counted_but_fusions_are_not() -> void:
	var legendary := UpgradeRollFixture.option("phoenix", UpgradeRarity.Rarity.LEGENDARY, 1)
	var fusion := UpgradeRollFixture.fusion("storm", PackedStringArray())
	var state := UpgradeRollFixture.state_for([legendary, fusion] as Array[AbilityUpgradeOption])

	state.apply(legendary)
	state.apply(fusion)

	assert_eq(state.get_legendary_pick_count(), 1)


func test_a_fusion_replaces_its_requirements_and_two_slots_become_one() -> void:
	var wave := UpgradeRollFixture.unlock_option(
		"fire_wave", UnlockAbilityEffect.Unlockable.FIREWAVE
	)
	var cloak := UpgradeRollFixture.unlock_option(
		"flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	)
	var storm := UpgradeRollFixture.fusion(
		"firestorm", PackedStringArray(["fire_wave", "flame_cloak"])
	)
	var state := UpgradeRollFixture.state_for([wave, cloak, storm] as Array[AbilityUpgradeOption])
	state.apply(wave)
	state.apply(cloak)
	assert_eq(state.get_active_ability_count(), 3)

	state.apply(storm)

	assert_true(state.is_replaced("fire_wave"))
	assert_true(state.is_replaced("flame_cloak"))
	assert_false(state.is_ability_active(DungeonAbility.Id.FIREWAVE))
	assert_false(state.is_ability_active(DungeonAbility.Id.FLAME_CLOAK))
	assert_eq(
		state.get_active_ability_count(),
		1,
		"nur der Feuerball; die Verschmelzung bringt ihre eigene"
	)


func test_the_effect_of_each_stack_comes_from_the_option() -> void:
	var staged := UpgradeRollFixture.option("staged")
	var first := DamageBonusEffect.new()
	var later := DamageBonusEffect.new()
	staged.effect = first
	staged.later_stack_effects = [later] as Array[AbilityUpgradeEffect]
	var state := UpgradeRollFixture.state_for([staged] as Array[AbilityUpgradeOption])

	state.apply(staged)
	state.apply(staged)
	state.apply(staged)

	assert_eq(state.get_chosen_effects(), [first, later, later] as Array[AbilityUpgradeEffect])


func test_only_the_first_stack_can_grant_the_ability() -> void:
	var staged := UpgradeRollFixture.unlock_option(
		"flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	)
	staged.later_stack_effects = [DamageBonusEffect.new()] as Array[AbilityUpgradeEffect]
	var state := UpgradeRollFixture.state_for([staged] as Array[AbilityUpgradeOption])

	state.apply(staged)
	state.apply(staged)

	assert_eq(state.get_active_ability_count(), 2, "Feuerball und Mantel, nicht doppelt")
