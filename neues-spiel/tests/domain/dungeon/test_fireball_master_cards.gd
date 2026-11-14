extends GutTest

# Neu (PRD Feuerball-Talentbaum 4.4 und 5, Rang 5): Meisterkarten. Eine Karte mit
# `required_mastery_nodes` ist nur ziehbar, wenn alle diese Talent-Knoten gewählt sind (ein Filter
# vor der Ziehung, keine zweite Ziehung). Die drei Karten: Korona (Schweif aus Pfützen),
# Splitterregen (Splitter zerfallen noch einmal) und Flächenbrand (größere Pfützen, die
# verschmelzen).


func _card(card_id: String, required: Array[StringName]) -> AbilityUpgradeOption:
	var card := AbilityUpgradeOption.new()
	card.id = card_id
	card.required_mastery_nodes = required
	return card


func _puddle(radius_px: float = 50.0) -> FirePuddleParams:
	var params := FirePuddleParams.new()
	params.radius_px = radius_px
	params.duration_ms = 2000.0
	return params


func _wildfire(merges: bool) -> FireballTalents:
	var effect := WildfireEffect.new()
	effect.radius_bonus_percent = 50.0
	effect.merges = merges
	effect.merge_extra_ms = 1000.0
	effect.max_radius_multiplier = 3.0
	return AbilityEffectTally.from_effects([effect] as Array[AbilityUpgradeEffect]).fireball_talents


func test_a_card_without_requirement_is_always_unlocked() -> void:
	assert_true(_card("plain", []).is_unlocked_by_mastery([]))


func test_a_master_card_needs_every_listed_talent() -> void:
	var korona := _card("korona", [&"sonnenfeuer", &"meisterkarte"])

	assert_false(korona.is_unlocked_by_mastery([&"sonnenfeuer"] as Array[StringName]))
	assert_true(
		korona.is_unlocked_by_mastery([&"sonnenfeuer", &"meisterkarte"] as Array[StringName])
	)


func test_the_filter_keeps_only_the_card_of_the_chosen_rank_four_talent() -> void:
	var options: Array[AbilityUpgradeOption] = [
		_card("plain", []),
		_card("korona", [&"sonnenfeuer", &"meisterkarte"]),
		_card("splitterregen", [&"splitterglut", &"meisterkarte"]),
	]

	var remaining := LevelUpChoices.filter_by_mastery(
		options, [&"splitterglut", &"meisterkarte"] as Array[StringName]
	)

	assert_eq(remaining.size(), 2)
	assert_eq(remaining[0].id, "plain")
	assert_eq(remaining[1].id, "splitterregen")


func test_the_chosen_node_ids_follow_the_ranks_and_skip_open_ones() -> void:
	var tree := MasteryFixture.build_tree()

	var chosen := MasteryCalc.chosen_node_ids(
		MasteryFixture.progress(5000, [1] as Array[int]), tree
	)
	var open := MasteryCalc.chosen_node_ids(MasteryFixture.progress(5000), tree)

	assert_eq(chosen, [&"b", &"c"] as Array[StringName])
	assert_eq(open, [&"c"] as Array[StringName], "Rang 1 offen, Rang 2 von selbst gewählt")


func test_the_highest_stage_of_shard_rain_counts() -> void:
	var first := ShardRainEffect.new()
	first.count = 2
	var second := ShardRainEffect.new()
	second.count = 3

	var tally := AbilityEffectTally.from_effects([first, second] as Array[AbilityUpgradeEffect])

	assert_eq(tally.fireball_talents.shard_resplit_count, 3)


func test_wildfire_makes_puddles_bigger() -> void:
	var field := EmberPuddleField.new()

	field.spawn(Vector2.ZERO, 100.0, _puddle(), _wildfire(false))

	assert_almost_eq(field.get_puddles()[0].radius_px, 75.0, 0.0001)


func test_without_merging_touching_puddles_stay_apart() -> void:
	var field := EmberPuddleField.new()
	var params := _puddle()

	field.spawn(Vector2.ZERO, 100.0, params, _wildfire(false))
	field.spawn(Vector2(100.0, 0.0), 100.0, params, _wildfire(false))

	assert_eq(field.get_puddles().size(), 2)


func test_touching_puddles_merge_into_one_that_burns_longer() -> void:
	var field := EmberPuddleField.new()
	var params := _puddle()
	var growth := _wildfire(true)
	field.spawn(Vector2.ZERO, 100.0, params, growth)
	field.advance(1500.0, [] as Array[TargetCandidate])

	field.spawn(Vector2(100.0, 0.0), 200.0, params, growth)

	var puddles := field.get_puddles()
	assert_eq(puddles.size(), 1)
	assert_almost_eq(puddles[0].position.x, 50.0, 0.0001, "gleich große Flächen: die Mitte")
	assert_almost_eq(puddles[0].radius_px, sqrt(2.0) * 75.0, 0.0001, "Flächen addiert")
	assert_eq(puddles[0].remaining_ms, 3000.0, "2 s wie neu plus 1 s")
	assert_almost_eq(puddles[0].damage_per_tick, 40.0, 0.0001, "der stärkere Takt")


func test_a_merged_puddle_grows_at_most_to_its_limit() -> void:
	var field := EmberPuddleField.new()
	var params := _puddle()
	var growth := _wildfire(true)

	for _index in 30:
		field.spawn(Vector2.ZERO, 100.0, params, growth)

	assert_eq(field.get_puddles().size(), 1)
	assert_almost_eq(field.get_puddles()[0].radius_px, 150.0, 0.0001, "dreimal der Grundradius")


func test_the_effects_check_themselves() -> void:
	var korona := KoronaEffect.new()
	var shard_rain := ShardRainEffect.new()
	shard_rain.count = 0
	var wildfire := WildfireEffect.new()
	wildfire.max_radius_multiplier = 0.5

	assert_eq(korona.validate(), ["trail fehlt."] as Array[String])
	korona.trail = _puddle()
	assert_eq(korona.validate(), [] as Array[String])
	assert_false(shard_rain.validate().is_empty())
	assert_false(wildfire.validate().is_empty())


func test_the_strength_texts_name_the_values() -> void:
	var texts := UpgradeStrengthTexts.new()
	var wildfire := WildfireEffect.new()
	wildfire.merges = true

	assert_eq(wildfire.describe_strength(texts), "+50 % Pfützenradius, Pfützen verschmelzen (+1 s)")
	assert_eq(ShardRainEffect.new().describe_strength(texts), "Splitter zerfallen noch einmal in 2")


func test_the_master_cards_are_the_unlocked_cards_with_a_talent_requirement() -> void:
	var options: Array[AbilityUpgradeOption] = [
		_card("plain", []),
		_card("korona", [&"sonnenfeuer"]),
		_card("splitterregen", [&"splitterglut"]),
	]

	var cards := LevelUpChoices.find_master_cards(options, [&"sonnenfeuer"] as Array[StringName])

	assert_eq(cards.size(), 1)
	assert_eq(cards[0].id, "korona")
