extends GutTest

# Neu (Wunsch von Daniel, 30.11.2026), ohne TS-Vorlage: die zwei weiteren Boss-Stäbe. Das
# Runenzepter des Deathknight (0,75 Angriffsschaden, 4 Plätze, Runengeflecht: kein
# Abklingzeit-Preis) und der Hirtenstab der Seelen (1,75 Angriffsschaden, 2 bis 4 Plätze, je Stab
# fest aus seiner Instanz-ID gewürfelt).

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _staff(item_id: String) -> StaffItemDef:
	return _content.get_item(item_id) as StaffItemDef


func _rune_set(runes: Array) -> StaffRuneSet:
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	return StaffRuneSet.create(&"fireball", supports)


func test_both_staffs_are_valid_and_have_their_values() -> void:
	var rune_staff := _staff("deathknight_rune_staff")
	var shepherd_staff := _staff("soul_shepherd_staff")

	assert_eq(rune_staff.validate(), [] as Array[String])
	assert_eq(shepherd_staff.validate(), [] as Array[String])
	assert_almost_eq(rune_staff.attack_damage, 0.75, 0.0001)
	assert_eq(rune_staff.support_slot_count, 4)
	assert_true(rune_staff.staff_trait is StaffTraitNoCooldownPrice)
	assert_almost_eq(shepherd_staff.attack_damage, 1.75, 0.0001)
	assert_eq(shepherd_staff.support_slot_count, 2)
	assert_eq(shepherd_staff.support_slot_count_max, 4)
	assert_true(shepherd_staff.staff_trait is StaffTraitSoulHarvest)
	assert_eq(_content.validate(), [] as Array[String])


func test_the_deathknight_drops_the_rune_staff() -> void:
	var item_ids: Array[String] = []
	for drop in _content.get_boss_loot_table("deathknight").drops:
		item_ids.append(drop.item_id)

	assert_has(item_ids, "deathknight_rune_staff")


func test_the_rune_weave_drops_the_cooldown_price_but_keeps_the_damage_price() -> void:
	# Schwere Glut hat einen Abklingzeit-Preis, Mehrfachprojektile einen Schadens-Preis.
	var runes := _rune_set([["heavy_ember", 1], ["multi_projectile", 1]])
	var woven := (
		StaffLoadout.build(
			_staff("deathknight_rune_staff"), ItemQuality.Tier.NORMAL, runes, _content
		)
		as StaffLoadout
	)
	var plain := (
		StaffLoadout.build(_staff("iron_staff_resonance"), ItemQuality.Tier.NORMAL, runes, _content)
		as StaffLoadout
	)

	assert_gt(plain.get_cooldown_cost_percent(), 0.0, "sonst kostet Schwere Glut Abklingzeit")
	assert_almost_eq(woven.get_cooldown_cost_percent(), 0.0, 0.000001)
	assert_true(woven.has_rune_prices(), "der Schadens-Preis bleibt")
	var has_damage_price := false
	for effect in woven.effects:
		if effect is DamagePriceEffect:
			has_damage_price = true
		assert_false(effect is CooldownCostEffect)
	assert_true(has_damage_price)


func test_every_shepherd_staff_rolls_two_to_four_slots_and_keeps_them() -> void:
	var staff := _staff("soul_shepherd_staff")
	var config := _content.staff_config
	var seen: Dictionary[int, bool] = {}
	for index in 60:
		var instance_id := "staff-%d" % index
		var slots := StaffRules.support_slot_count_for(
			staff, ItemQuality.Tier.NORMAL, config, instance_id
		)
		assert_between(slots, 2, 4, instance_id)
		assert_eq(
			StaffRules.support_slot_count_for(staff, ItemQuality.Tier.NORMAL, config, instance_id),
			slots,
			"bei jedem Lesen dieselben"
		)
		seen[slots] = true
	assert_eq(seen.size(), 3, "2, 3 und 4 kommen vor")


func test_without_an_instance_the_shepherd_staff_has_its_lowest_slots() -> void:
	var staff := _staff("soul_shepherd_staff")

	assert_eq(
		StaffRules.support_slot_count_for(staff, ItemQuality.Tier.NORMAL, _content.staff_config), 2
	)
	assert_eq(
		StaffTexts.describe_slots(staff, ItemQuality.Tier.NORMAL, _content.staff_config),
		"Runenplätze: 1 Fertigkeits-Rune, 2 bis 4 Unterstützungs-Runen (je Stab gewürfelt)"
	)


func test_quality_never_lifts_a_rolled_staff_above_the_cap() -> void:
	var staff := _staff("soul_shepherd_staff")
	var config := _content.staff_config

	for index in 30:
		assert_lte(
			StaffRules.support_slot_count_for(
				staff, ItemQuality.Tier.ARTWORK, config, "staff-%d" % index
			),
			config.max_support_slots
		)


func test_the_loadout_and_the_tooltip_use_the_rolled_slots() -> void:
	var staff := _staff("soul_shepherd_staff")
	var config := _content.staff_config
	var instance_id := ""
	for index in 60:
		var candidate := "staff-%d" % index
		if StaffRules.get_base_slot_count(staff, candidate) == 4:
			instance_id = candidate
			break
	var runes := _rune_set([["pierce", 1], ["burst", 1], ["heavy_ember", 1], ["rapid_fire", 1]])

	var rolled := (
		StaffLoadout.build(staff, ItemQuality.Tier.NORMAL, runes, _content, instance_id)
		as StaffLoadout
	)
	var lowest := (
		StaffLoadout.build(staff, ItemQuality.Tier.NORMAL, runes, _content) as StaffLoadout
	)
	var lines := RuneTexts.build_staff_lines(
		staff, ItemQuality.Tier.NORMAL, runes, _content, _content.runes.ui, instance_id
	)

	assert_eq(rolled.get_active_runes().size(), 4)
	assert_eq(lowest.get_active_runes().size(), 2)
	assert_eq(lines[1], config.slots_format.format({"count": "4"}))
