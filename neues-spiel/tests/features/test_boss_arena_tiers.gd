extends ArenaCombatTestCase

# PRD Boss-Bedingungen, Etappe 2: Die Arena liest die gewählten Bedingungen
# (`BossArena.selected_condition_ids`), gibt ihre Werte dem Boss (Leben), wendet Schaden und Tempo
# selbst an und bucht die Stufe, die ihrer Zahl entspricht, samt Beute-Bonus. Echter Inhalt,
# Warlock: 100 Leben x1,4 (Gepanzert), Kontaktschaden 10 x1,25 (Wütend).

const CONTACT_POINT: Vector2 = Vector2(900.0, 546.5)


func after_each() -> void:
	BossArena.selected_condition_ids = PackedStringArray()
	super.after_each()


func _touch_the_boss(arena: BossArena) -> void:
	player_of(arena).place_at(CONTACT_POINT)
	arena.run_frame_with_aim(FRAME_S, Vector2(900.0, 300.0))


func test_without_conditions_it_is_the_fight_as_before() -> void:
	var arena := build_arena_with_boss()

	assert_eq(arena.get_boss().get_max_hp(), 100.0)
	assert_eq(arena.get_boss().tier_modifiers.affixes.size(), 0)
	_touch_the_boss(arena)
	assert_eq(arena.get_player_vitals().hp, 90.0)


func test_conditions_give_the_boss_more_life_and_more_damage() -> void:
	BossArena.selected_condition_ids = PackedStringArray(["armored", "furious"])

	var arena := build_arena_with_boss()

	assert_almost_eq(arena.get_boss().get_max_hp(), 100.0 * 1.4, 0.001)
	assert_eq(arena.get_boss().tier_modifiers.affixes.size(), 2)
	_touch_the_boss(arena)
	assert_almost_eq(arena.get_player_vitals().hp, 100.0 - 10.0 * 1.25, 0.001)


func test_a_condition_the_boss_does_not_know_does_not_count() -> void:
	BossArena.selected_condition_ids = PackedStringArray(["no_such_condition", "hasty"])

	var arena := build_arena_with_boss()

	assert_eq(arena.get_boss().tier_modifiers.affixes.size(), 1)


func test_the_booking_raises_the_highest_cleared_tier() -> void:
	start_game_with(SaveData.create_new(game_content))

	BossRunBooking.book("warlock", true, 10.0, 1000, 1, 2)

	assert_eq(GameState.get_highest_unlocked_boss_tier("warlock"), 4)
	assert_eq(GameState.save_data.boss_records["warlock"].highest_cleared_tier, 2)


func test_the_loot_of_a_higher_tier_has_more_cards_and_a_better_quality() -> void:
	# Warlock: 2 Karten; Stufe 3: eine mehr, in "Gut".
	var arena := build_arena_with_boss()

	var offer := BossRunBooking.roll_loot_offer(arena.encounter_config, 3, seeded(3))

	assert_eq(offer.offered_item_ids.size(), 3)
	assert_eq(offer.quality, ItemQuality.Tier.GOOD)
