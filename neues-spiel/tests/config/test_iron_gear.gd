extends GutTest

# PRD_Beute_Fortschrittskette 11: fünf Eisenteile in der Schmiede, je zu einem Kupferteil. Gleiche
# Form, Platz und Symbol wie das Gegenstück; Werte = Kupfer × 1,5, gerundet wie bei Kupfer (Leben
# ganz, sonst zwei Nachkommastellen, halbe nach oben), fest in den Item-Dateien. Rezept: so viele
# Eisenbarren wie das Gegenstück Kupferbarren, Zusatzmaterial verdoppelt (die Kupferrezepte haben
# keins), XP × 1,6, Schmiede-Level 10 bis 14. Verbessern wie beim Gegenstück, in Eisenbarren.
# `iron_hat` und `iron_shoulders` sind die Kupferteile (Spielstände) und bleiben, wie sie sind.
# Erwartete Werte von Hand aus den Kupfer-Dateien gerechnet.

const CONTENT_PATH: String = "res://src/config/game_content.tres"

## Eisenteil -> [Kupferteil, Name, Schmiede-Level, Barren, XP].
const PAIRS: Dictionary[String, Array] = {
	"iron_helmet": ["iron_hat", "Eisenhelm", 10, 3, 48],
	"iron_pauldrons": ["iron_shoulders", "Eisenschultern", 11, 5, 56],
	"iron_gloves": ["copper_gloves", "Eisenhandschuhe", 12, 3, 40],
	"iron_greaves": ["copper_legs", "Eisenbeinschienen", 13, 5, 64],
	"iron_boots": ["copper_boots", "Eisenstiefel", 14, 2, 48],
}

var _content: GameContent


func before_each() -> void:
	_content = load(CONTENT_PATH) as GameContent


func _item(item_id: String) -> GridEquipmentItemDef:
	return _content.get_item(item_id) as GridEquipmentItemDef


func _recipe_for(item_id: String) -> SmithingRecipeDef:
	for recipe in _content.smithing_recipes:
		if recipe.output_item_id == item_id:
			return recipe
	return null


func test_every_iron_item_has_the_shape_slot_and_symbol_of_its_copper_part() -> void:
	for iron_id in PAIRS:
		var iron := _item(iron_id)
		var copper := _item(PAIRS[iron_id][0])
		assert_not_null(iron, iron_id)
		assert_eq(iron.display_name, PAIRS[iron_id][1])
		assert_eq(iron.shape.rows, copper.shape.rows, iron_id)
		assert_eq(iron.equipment_slot, copper.equipment_slot, iron_id)
		# Seit den Formbildern hat jedes Teil sein eigenes Bild (PRD Stäbe/Runen/Passivbaum 8.2).
		assert_eq(iron.icon_ref, "equip-%s" % iron_id, iron_id)


func test_the_values_are_one_and_a_half_times_the_copper_values() -> void:
	# Kupferhut 5 Leben, 0,05 Regeneration; Kupferschultern 15 und 0,15; Kupferhandschuhe 50 Leben;
	# Kupferbeinschienen 15 Leben, 0,1 Regeneration, 0,1 Angriffsschaden; Kupferstiefel 0,15
	# Regeneration, 50 Tempo. Wunsch von Daniel (20.11.2026): drei Teile haben drei Werte; der Helm
	# bekommt dafür +1,5 % kritische Trefferchance (wie der Kupferring), die Stiefel +3 %
	# Abklingzeitverringerung (Warlock-Stiefel: 5 %).
	var expected: Dictionary[String, Dictionary] = {
		"iron_helmet":
		{
			Stats.StatKey.MAX_HP: 8.0,
			Stats.StatKey.HP_REGEN: 0.08,
			Stats.StatKey.CRIT_CHANCE: 0.015,
		},
		"iron_pauldrons": {Stats.StatKey.MAX_HP: 23.0, Stats.StatKey.HP_REGEN: 0.23},
		"iron_gloves": {Stats.StatKey.MAX_HP: 75.0},
		"iron_greaves":
		{
			Stats.StatKey.MAX_HP: 23.0,
			Stats.StatKey.HP_REGEN: 0.15,
			Stats.StatKey.ATTACK_DAMAGE: 0.15,
		},
		"iron_boots":
		{
			Stats.StatKey.HP_REGEN: 0.23,
			Stats.StatKey.MOVE_SPEED: 75.0,
			Stats.StatKey.COOLDOWN_REDUCTION: 0.03,
		},
	}
	for iron_id in expected:
		var stats := _item(iron_id).stats
		var copper_stats := _item(PAIRS[iron_id][0]).stats
		for definition in Stats.get_definitions():
			var value: float = expected[iron_id].get(definition.key, 0.0)
			assert_almost_eq(stats.get_value(definition.key), value, 0.0001, iron_id)
			if copper_stats.get_value(definition.key) == 0.0:
				continue  # ein Zusatzwert, den das Kupferteil nicht hat
			assert_almost_eq(
				stats.get_value(definition.key),
				copper_stats.get_value(definition.key) * 1.5,
				0.51,
				"%s ist Kupfer × 1,5" % iron_id
			)


func test_every_recipe_costs_iron_ingots_like_its_copper_recipe_and_gives_more_xp() -> void:
	for iron_id in PAIRS:
		var recipe := _recipe_for(iron_id)
		var copper_recipe := _recipe_for(PAIRS[iron_id][0])
		assert_not_null(recipe, iron_id)
		assert_eq(recipe.required_level, PAIRS[iron_id][2], iron_id)
		assert_eq(
			recipe.inputs.size(), 1, "%s: nur Barren (Kupfer hat kein Zusatzmaterial)" % iron_id
		)
		assert_eq(recipe.inputs[0].item_id, "ingot_iron", iron_id)
		assert_eq(recipe.inputs[0].quantity, PAIRS[iron_id][3], iron_id)
		assert_eq(recipe.inputs[0].quantity, copper_recipe.inputs[0].quantity, iron_id)
		assert_eq(recipe.xp_reward, PAIRS[iron_id][4], iron_id)
		assert_eq(recipe.xp_reward, roundi(copper_recipe.xp_reward * 1.6), iron_id)


func test_upgrading_works_like_the_copper_part_but_in_iron_ingots() -> void:
	var upgrades := _content.item_upgrade_config
	for iron_id in PAIRS:
		var iron_upgrade := upgrades.get_upgrade_def(iron_id)
		var copper_upgrade := upgrades.get_upgrade_def(PAIRS[iron_id][0])
		assert_not_null(iron_upgrade, iron_id)
		assert_eq(iron_upgrade.steps.size(), copper_upgrade.steps.size(), iron_id)
		for step_index in iron_upgrade.steps.size():
			var step := iron_upgrade.steps[step_index]
			var copper_step := copper_upgrade.steps[step_index]
			assert_eq(step.bonus_percent, copper_step.bonus_percent, iron_id)
			assert_eq(step.cost.size(), 1, iron_id)
			assert_eq(step.cost[0].item_id, "ingot_iron", iron_id)
			assert_eq(step.cost[0].quantity, copper_step.cost[0].quantity, iron_id)


func test_the_copper_hat_and_shoulders_keep_their_ids() -> void:
	assert_eq(_item("iron_hat").display_name, "Kupferhut")
	assert_eq(_item("iron_shoulders").display_name, "Kupferschultern")
	assert_eq(_recipe_for("iron_hat").inputs[0].item_id, "ingot_copper")


func test_the_content_with_the_iron_gear_is_valid() -> void:
	assert_eq(_content.validate(), [] as Array[String])
