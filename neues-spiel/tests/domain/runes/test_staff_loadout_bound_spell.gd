extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.1, Etappe 10): Der Aufbau des Stabs kennt den gebundenen
# Zauber und den Auslöser. Wirken kann er nur in einem Boss-Stab und nur mit beiden Runen; fehlt der
# Auslöser, tut er nichts.

var _content: GameContent


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent


func _build(staff_id: String, rune_set: StaffRuneSet) -> StaffLoadout:
	var staff := _content.get_item(staff_id) as StaffItemDef
	return StaffLoadout.build(staff, ItemQuality.Tier.NORMAL, rune_set, _content) as StaffLoadout


func test_a_boss_staff_with_both_runes_has_a_bound_spell() -> void:
	var rune_set := (
		StaffRuneSet
		. create(AbilityHit.SOURCE_FIREBALL)
		. with_bound_skill(AbilityHit.SOURCE_PULSE)
		. with_trigger(&"trigger_crit", 2)
	)

	var loadout := _build("warlock_staff", rune_set)

	assert_true(loadout.has_bound_spell())
	assert_eq(loadout.bound_skill_rune.ability_id, DungeonAbility.Id.PULSE)
	assert_eq(loadout.trigger_rune.id, &"trigger_crit")
	assert_eq(loadout.trigger_level, 2)
	assert_eq(loadout.get_start_ability_id(), DungeonAbility.Id.FIREBALL)


func test_without_a_trigger_the_bound_spell_does_nothing() -> void:
	var rune_set := StaffRuneSet.create(AbilityHit.SOURCE_FIREBALL).with_bound_skill(
		AbilityHit.SOURCE_PULSE
	)

	var loadout := _build("warlock_staff", rune_set)

	assert_not_null(loadout.bound_skill_rune)
	assert_null(loadout.trigger_rune)
	assert_false(loadout.has_bound_spell())


func test_a_staff_without_the_slots_has_no_bound_spell() -> void:
	var rune_set := (
		StaffRuneSet
		. create(AbilityHit.SOURCE_FIREBALL)
		. with_bound_skill(AbilityHit.SOURCE_PULSE)
		. with_trigger(&"trigger_crit", 1)
	)

	var loadout := _build("novice_staff", rune_set)

	assert_null(loadout.bound_skill_rune)
	assert_null(loadout.trigger_rune)
	assert_false(loadout.has_bound_spell())


func test_the_same_spell_in_both_slots_is_no_bound_spell() -> void:
	var rune_set := (
		StaffRuneSet
		. create(AbilityHit.SOURCE_PULSE)
		. with_bound_skill(AbilityHit.SOURCE_PULSE)
		. with_trigger(&"trigger_crit", 1)
	)

	assert_false(_build("warlock_staff", rune_set).has_bound_spell())
