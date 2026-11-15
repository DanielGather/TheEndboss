extends GutTest

# Neu (PRD Account-Meilensteine 4.5, 9; seit 15.11.2026 der Passivbaum): Die Boni addieren sich zu
# den Endwerten wie ein flacher Bonus der Ausrüstung; im Dungeon zählen sie mit dem Gewicht der
# Ausrüstung (nicht voll wie die Basis). Die Aufschlüsselung nennt sie getrennt. Echte Inhalte.

var _content: GameContent = SaveFixture.load_content()


func _bonus(stat: Stats.StatKey, value: float) -> StatBlock:
	var block := StatBlock.new()
	block.set_value(stat, value)
	return block


func test_a_passive_bonus_adds_to_the_final_value_like_equipment() -> void:
	var plain := CharacterStats.compute_final_stats([], {}, _content)

	var boosted := CharacterStats.compute_final_stats(
		[], {}, _content, {}, _bonus(Stats.StatKey.ATTACK_DAMAGE, 1.2)
	)

	assert_almost_eq(boosted.attack_damage.total, plain.attack_damage.total + 1.2, 0.0001)
	assert_almost_eq(boosted.attack_damage.flat_bonus, 1.2, 0.0001)
	assert_almost_eq(boosted.attack_damage.passive_bonus, 1.2, 0.0001)
	assert_eq(boosted.attack_damage.base, plain.attack_damage.base, "die Basis bleibt")


func test_in_the_dungeon_the_bonus_counts_with_the_weight_of_equipment() -> void:
	var weights := _content.dungeon.stat_weights
	var plain := CharacterStats.compute_final_stats([], {}, _content)
	var boosted := CharacterStats.compute_final_stats(
		[], {}, _content, {}, _bonus(Stats.StatKey.MOVE_SPEED, 20.0)
	)

	var dungeon := DungeonStatCalc.compute_dungeon_stats(boosted, _content)

	var weight := weights.get_weight(Stats.StatKey.MOVE_SPEED)
	assert_almost_eq(dungeon.move_speed.total, plain.move_speed.total + 20.0 * weight, 0.0001)
	assert_almost_eq(dungeon.move_speed.passive_bonus, 20.0 * weight, 0.0001)


func test_the_breakdown_names_the_passive_tree_apart_from_the_equipment() -> void:
	var definition := Stats.get_definition(Stats.StatKey.MAX_HP)
	var breakdown := StatBreakdown.create(100.0, 150.0, 0.0, 250.0, 0.0, 100.0)

	assert_eq(
		StatRow.format_breakdown(definition, breakdown),
		"Basis 100 · Ausrüstung +50 · Passivbaum +100 · Gesamt 250"
	)
