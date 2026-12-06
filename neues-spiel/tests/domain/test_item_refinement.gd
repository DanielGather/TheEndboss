extends GutTest

# Neu, ohne TS-Vorlage (PRD Essenzen 2, 5): Veredelung und Extra-Sockel je Stück im Spielstand
# (Schema 22), in den Werten und bei den Sockeln.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const HP := Stats.StatKey.MAX_HP

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _refined(bonus: float, sockets: int = 0) -> ItemRefinement:
	var bonuses: Dictionary[Stats.StatKey, float] = {HP: bonus}
	return ItemRefinement.create(bonuses, sockets)


func test_a_refinement_survives_the_document() -> void:
	var refinement := _refined(0.1, 2)

	var read := ItemRefinement.from_dict(refinement.to_dict())

	assert_almost_eq(read.stat_bonuses[HP], 0.1, 0.0001)
	assert_eq(read.extra_sockets, 2)


func test_a_broken_refinement_is_refused() -> void:
	assert_null(ItemRefinement.from_dict({"stats": {"NO_STAT": 0.1}, "extra_sockets": 0}))
	assert_null(ItemRefinement.from_dict({"stats": {}, "extra_sockets": -1}))
	assert_null(ItemRefinement.from_dict({"stats": {}}))
	assert_null(ItemRefinement.from_dict("kaputt"))


func test_the_save_keeps_the_refinements() -> void:
	var refinements: Dictionary[String, ItemRefinement] = {"hat-1": _refined(0.2, 1)}
	var save_data := SaveData.create_new(_content)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_item_refinements(refinements)
	)

	var loaded := SaveData.from_dict(save_data.to_dict(), _content)

	assert_true(loaded.is_ok, loaded.message)
	var meta := (loaded as LoadedSave).save_data.meta_progression
	assert_almost_eq(meta.get_refinement("hat-1").stat_bonuses[HP], 0.2, 0.0001)
	assert_eq(meta.get_extra_sockets("hat-1"), 1)
	assert_eq(meta.get_extra_sockets("other"), 0)


func test_a_refined_stat_counts_in_the_final_stats() -> void:
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-1", "gear_head", 0, 0, 0)]
	# Der Helm würfelt 9 Leben (`SaveFixture.hat_values`); +10 % veredelt sind 0,9 mehr.
	var gear := SaveFixture.gear_store({"hat-1": SaveFixture.hat_values()})
	var refinements: Dictionary[String, ItemRefinement] = {"hat-1": _refined(0.1)}

	var plain := CharacterStats.compute_final_stats(
		active, {}, _content, {}, null, null, {}, {}, 0, null, gear
	)
	var refined := CharacterStats.compute_final_stats(
		active, {}, _content, {}, null, null, {}, refinements, 0, null, gear
	)

	assert_almost_eq(refined.get_breakdown(HP).total - plain.get_breakdown(HP).total, 0.9, 0.0001)


func test_the_item_stats_show_the_refinement() -> void:
	var shown := CharacterStats.compute_item_stats(
		"gear_head",
		0,
		_content,
		null,
		1.0,
		_refined(0.1).get_stat_bonus(),
		SaveFixture.hat_values()
	)

	# 9 Leben gewürfelt (`SaveFixture.hat_values`), +10 % veredelt.
	assert_almost_eq(shown.get_value(HP), 9.9, 0.0001)


func test_extra_sockets_add_up_to_the_maximum() -> void:
	var ring := _content.get_item("gear_ring")
	var config := _content.socket_config
	var base := SocketRules.count_for(ring, ItemQuality.Tier.NORMAL, config)

	assert_eq(SocketRules.count_for(ring, ItemQuality.Tier.NORMAL, config, 1), base + 1)
	assert_eq(SocketRules.count_for(ring, ItemQuality.Tier.NORMAL, config, 9), config.max_sockets)
	assert_eq(config.max_sockets, 4)


func test_an_item_without_sockets_gets_no_extra_ones() -> void:
	var gloves := _content.get_item("gear_hands")

	assert_eq(SocketRules.count_for(gloves, ItemQuality.Tier.NORMAL, _content.socket_config, 2), 0)


func test_forgetting_refinements_of_salvaged_items() -> void:
	var refinements: Dictionary[String, ItemRefinement] = {
		"hat-1": _refined(0.1), "hat-2": _refined(0.2)
	}
	var meta := MetaProgressionState.create_empty().with_item_refinements(refinements)

	var after := meta.without_item_data_of(["hat-1"] as Array[String])

	assert_null(after.get_refinement("hat-1"))
	assert_not_null(after.get_refinement("hat-2"))


func test_both_resets_forget_the_refinements() -> void:
	var refinements: Dictionary[String, ItemRefinement] = {"hat-1": _refined(0.1)}
	var meta := MetaProgressionState.create_empty().with_item_refinements(refinements)
	var config := MetaProgressionResetConfig.new()

	assert_eq(MetaProgressionReset.on_soft_reset(meta, config).item_refinements.size(), 0)
	assert_eq(MetaProgressionReset.on_hard_reset(meta, config).item_refinements.size(), 0)
