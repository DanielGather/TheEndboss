extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 6, Etappe 2): Beim Laden räumt `StaffRuneCleanup` auf, was an den
# Runen der Stäbe nicht mehr passt; aussortierte Runen kommen ins Lager. Der Lehrlingsstab hat
# 1 Platz für Unterstützungs-Runen (PRD 4.3).

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _save(rune_sets: Dictionary[String, StaffRuneSet]) -> SaveData:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("staff-1", "novice_staff", 0, 0, 0),
		GridItemEntry.create("hat-1", "gear_head", 2, 0, 0),
	]
	var save_data := SaveData.create_new(_content).with_holdings(ItemHoldings.create([], storage))
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func test_a_save_whose_runes_all_fit_stays_as_it_is() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 2)}
	var save_data := _save({"staff-1": StaffRuneSet.create(&"fireball", supports)})

	assert_same(StaffRuneCleanup.clean(save_data, _content), save_data)


func test_runes_of_a_missing_staff_return_to_the_storage() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 2)}
	var save_data := _save({"gone": StaffRuneSet.create(&"fireball", supports)})

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	assert_false(cleaned.meta_progression.staff_runes.has_runes("gone"))
	assert_eq(cleaned.holdings.count_of("rune_pierce_2"), 1)
	assert_eq(cleaned.holdings.count_of("skill_rune_fireball"), 1)


func test_runes_on_something_that_is_no_staff_return_to_the_storage() -> void:
	var save_data := _save({"hat-1": StaffRuneSet.create(&"fireball")})

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	assert_false(cleaned.meta_progression.staff_runes.has_runes("hat-1"))
	assert_eq(cleaned.holdings.count_of("skill_rune_fireball"), 1)


func test_a_rune_in_a_slot_the_staff_no_longer_has_returns_to_the_storage() -> void:
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"pierce", 1), 1: SocketedRune.create(&"burst", 3)
	}
	var save_data := _save({"staff-1": StaffRuneSet.create(&"fireball", supports)})

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	var rune_set := cleaned.meta_progression.staff_runes.get_set("staff-1")
	assert_eq(rune_set.skill_rune_id, &"fireball")
	assert_eq(rune_set.get_occupied_slots(), [0] as Array[int])
	assert_eq(cleaned.holdings.count_of("rune_burst_3"), 1)


func test_unknown_runes_disappear() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"no_such_rune", 1)}
	var save_data := _save({"staff-1": StaffRuneSet.create(&"no_such_skill", supports)})

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	assert_false(cleaned.meta_progression.staff_runes.has_runes("staff-1"))
	assert_eq(
		cleaned.holdings.get_all_entries().size(), save_data.holdings.get_all_entries().size()
	)
