extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 4, Etappe 1): die sechs Stäbe, ihre Eigenschaften, die
# `StaffConfig`, Rezepte und Boss-Beute. Erwartete Werte aus der Tabelle in PRD 4.3.

const STAFF_CONFIG_PATH: String = "res://src/config/runes/staff_config.tres"

## Item-ID -> [Zellen der Form, Plätze für Unterstützungs-Runen, Klasse der Eigenschaft oder null].
var _expected: Dictionary[String, Array] = {
	"novice_staff": [3, 1, null],
	"copper_staff": [3, 1, StaffTraitRuneLevelBonus],
	"iron_staff_resonance": [4, 2, StaffTraitDuplicateSupport],
	"iron_staff_volley": [4, 2, StaffTraitVolley],
	"warlock_staff": [4, 2, StaffTraitFocusedProjectiles],
	"deathknight_staff": [6, 2, StaffTraitLifePrice],
}
var _content: GameContent


func before_all() -> void:
	_content = load(SaveFixture.GAME_CONTENT_PATH) as GameContent


func test_all_six_staffs_are_valid_weapons_with_their_slots_and_trait() -> void:
	for item_id in _expected:
		var staff := _content.get_item(item_id) as StaffItemDef
		assert_not_null(staff, item_id)
		if staff == null:
			continue
		assert_eq(staff.validate(), [] as Array[String], item_id)
		assert_eq(staff.equipment_slot, GridEquipmentItemDef.EquipmentSlot.WEAPON, item_id)
		assert_eq(staff.shape.get_cells().size(), _expected[item_id][0], item_id + " Zellen")
		assert_eq(staff.support_slot_count, _expected[item_id][1], item_id + " Plätze")
		var trait_script: Script = _expected[item_id][2]
		if trait_script == null:
			assert_null(staff.staff_trait, item_id + " hat keine Eigenschaft")
		else:
			assert_true(is_instance_of(staff.staff_trait, trait_script), item_id + " Eigenschaft")
			assert_eq(staff.staff_trait.validate(), [] as Array[String], item_id)
		assert_true(staff.accent_color.a > 0.0, item_id + " hat eine Akzentfarbe")


func test_staffs_carry_no_stat_block_values_and_no_sockets() -> void:
	for item_id in _expected:
		var staff := _content.get_item(item_id) as StaffItemDef
		for stat_key: Stats.StatKey in Stats.StatKey.values():
			assert_eq(staff.stats.get_value(stat_key), 0.0, item_id)
		assert_eq(
			SocketRules.count_for(staff, ItemQuality.Tier.ARTWORK, _content.socket_config),
			0,
			item_id
		)


func test_no_trait_text_names_a_single_spell() -> void:
	for item_id in _expected:
		var staff := _content.get_item(item_id) as StaffItemDef
		if staff.staff_trait == null:
			continue
		var text := (staff.staff_trait.display_name + " " + staff.staff_trait.describe()).to_lower()
		assert_false(text.contains("feuerball"), item_id)
		assert_false(text.contains("{"), item_id + ": Platzhalter ersetzt")


func test_the_staff_config_is_valid_and_matches_the_prd() -> void:
	var config := load(STAFF_CONFIG_PATH) as StaffConfig

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.extra_support_slots_by_quality, [0, 0, 0, 1, 1] as Array[int])
	assert_eq(config.max_support_slots, 4)
	assert_eq(config.starter_staff_item_id, "novice_staff")
	assert_same(_content.staff_config, config)
	assert_eq(_content.validate(), [] as Array[String])


func test_the_forge_makes_three_staffs() -> void:
	# Mengen und XP wie das 2×3-Teil derselben Stufe (Kupferbeinschienen 5 Barren / 40 XP ab
	# Level 1, Eisenbeinschienen 5 Barren / 64 XP ab Level 13).
	var copper := _content.get_smithing_recipe("craft_copper_staff")
	var copper_legs := _content.get_smithing_recipe("craft_copper_legs")
	assert_eq(copper.output_item_id, "copper_staff")
	assert_eq(copper.required_level, copper_legs.required_level)
	assert_eq(copper.xp_reward, copper_legs.xp_reward)
	assert_eq(copper.inputs[0].item_id, "ingot_copper")
	assert_eq(copper.inputs[0].quantity, copper_legs.inputs[0].quantity)
	var iron_greaves := _content.get_smithing_recipe("craft_iron_greaves")
	for staff_id: String in ["iron_staff_resonance", "iron_staff_volley"]:
		var recipe := _content.get_smithing_recipe("craft_" + staff_id)
		assert_eq(recipe.output_item_id, staff_id)
		assert_eq(recipe.required_level, iron_greaves.required_level, staff_id)
		assert_eq(recipe.xp_reward, iron_greaves.xp_reward, staff_id)
		assert_eq(recipe.inputs[0].item_id, "ingot_iron", staff_id)
		assert_eq(recipe.inputs[0].quantity, iron_greaves.inputs[0].quantity, staff_id)


func test_warlock_and_deathknight_drop_their_staff_with_weight_six() -> void:
	var expected: Dictionary[String, String] = {
		"warlock": "warlock_staff", "deathknight": "deathknight_staff"
	}
	for boss_id in expected:
		var loot_table := _content.get_boss_loot_table(boss_id)
		var weight := -1.0
		for drop in loot_table.drops:
			if drop.item_id == expected[boss_id]:
				weight = drop.drop_chance
		assert_eq(weight, 6.0, boss_id)
