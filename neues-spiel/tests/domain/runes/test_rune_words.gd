extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.1, Etappe 13): Runenwörter im Stab erkennen. Benachbart,
# in Reihenfolge, nur wirkende Runen (Leitrune und unpassende unterbrechen), Stufe = niedrigste
# Stufe gedeckelt auf 3, Wortgewalt +1, jede Rune in höchstens einem Wort (links gewinnt),
# verderbte Runen zählen, fünf Plätze.

var _content: GameContent
var _store: CorruptedRunes


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_store = CorruptedRunes.create_empty()


func _staff() -> StaffItemDef:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	return staff


func _plain(rune_id: StringName, level: int = 1) -> SocketedRune:
	return SocketedRune.create(rune_id, level)


func _corrupted(rune_id: StringName, level: int, bonus_id: StringName) -> SocketedRune:
	var instance_id := _store.next_instance_id()
	_store = _store.with_new_rune(rune_id, level, bonus_id, Element.Kind.NONE)
	return SocketedRune.create(rune_id, level, instance_id)


func _loadout(
	supports: Dictionary[int, SocketedRune], skill := &"fireball", rules: StaffRuneRules = null
) -> StaffLoadout:
	var outcome := StaffLoadout.build(
		_staff(),
		ItemQuality.Tier.MASTERWORK,
		StaffRuneSet.create(skill, supports),
		_content,
		"",
		_store,
		rules
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _word_ids(loadout: StaffLoadout) -> Array[StringName]:
	var ids: Array[StringName] = []
	for rune_word in loadout.rune_words:
		ids.append(rune_word.word.id)
	return ids


func _five_slot_rules() -> StaffRuneRules:
	var rules := StaffRuneRules.new()
	rules.extra_support_slots = 5
	return rules


func test_adjacent_runes_in_order_form_the_word() -> void:
	var loadout := _loadout({0: _plain(&"multi_projectile"), 1: _plain(&"rapid_fire")})
	assert_eq(_word_ids(loadout), [&"barrage"] as Array[StringName])
	assert_eq(loadout.rune_words[0].slot_indices, [0, 1] as Array[int])
	assert_eq(loadout.rune_words[0].level, 1)


func test_the_rule_is_added_to_the_effects() -> void:
	var loadout := _loadout({0: _plain(&"multi_projectile"), 1: _plain(&"rapid_fire")})
	var tally := AbilityEffectTally.from_effects(loadout.effects)
	assert_eq(tally.rune_words.barrage_every, 5)
	assert_eq(tally.rune_words.barrage_factor, 2)


func test_the_word_does_not_change_the_measured_power() -> void:
	var with_word := _loadout({0: _plain(&"multi_projectile"), 1: _plain(&"rapid_fire")})
	var reversed := _loadout({0: _plain(&"rapid_fire"), 1: _plain(&"multi_projectile")})
	assert_true(reversed.rune_words.is_empty())
	var with_tally := AbilityEffectTally.from_effects(with_word.effects)
	var reversed_tally := AbilityEffectTally.from_effects(reversed.effects)
	assert_almost_eq(with_tally.get_damage_factor(), reversed_tally.get_damage_factor(), 0.0001)
	assert_almost_eq(with_tally.cooldown_multiplier, reversed_tally.cooldown_multiplier, 0.0001)


func test_order_matters() -> void:
	var loadout := _loadout({0: _plain(&"rapid_fire"), 1: _plain(&"multi_projectile")})
	assert_true(loadout.rune_words.is_empty())


func test_an_empty_slot_breaks_the_word() -> void:
	var loadout := _loadout({0: _plain(&"multi_projectile"), 2: _plain(&"rapid_fire")})
	assert_true(loadout.rune_words.is_empty())


func test_the_word_may_start_in_any_slot() -> void:
	var loadout := _loadout(
		{0: _plain(&"pierce"), 1: _plain(&"multi_projectile"), 2: _plain(&"rapid_fire")}
	)
	assert_eq(_word_ids(loadout), [&"barrage"] as Array[StringName])
	assert_eq(loadout.rune_words[0].slot_indices, [1, 2] as Array[int])


func test_a_guide_rune_does_not_form_a_word_and_breaks_it() -> void:
	var guide_first := _loadout(
		{0: _corrupted(&"multi_projectile", 1, &"guide_rune"), 1: _plain(&"rapid_fire")}
	)
	assert_true(guide_first.rune_words.is_empty())
	var guide_between := _loadout(
		{
			0: _plain(&"multi_projectile"),
			1: _corrupted(&"pierce", 1, &"guide_rune"),
			2: _plain(&"rapid_fire"),
		}
	)
	assert_true(guide_between.rune_words.is_empty())


func test_a_corrupted_rune_counts_as_its_rune() -> void:
	var loadout := _loadout(
		{0: _corrupted(&"multi_projectile", 2, &"first_strike"), 1: _plain(&"rapid_fire", 2)}
	)
	assert_eq(_word_ids(loadout), [&"barrage"] as Array[StringName])
	assert_eq(loadout.rune_words[0].level, 2)


func test_after_a_voracious_rune_the_next_free_slot_is_its_neighbor() -> void:
	# Gefräßig belegt Platz 0 und 1; Platz 2 liegt direkt daneben.
	var loadout := _loadout(
		{0: _corrupted(&"multi_projectile", 1, &"voracious"), 2: _plain(&"rapid_fire")},
		&"fireball",
		_five_slot_rules()
	)
	assert_eq(_word_ids(loadout), [&"barrage"] as Array[StringName])
	assert_eq(loadout.rune_words[0].slot_indices, [0, 2] as Array[int])


func test_a_rune_that_does_not_fit_the_spell_does_not_count() -> void:
	# Der Pulsschlag ist kein Geschoss: Mehrfachprojektile wirkt bei ihm nicht.
	var loadout := _loadout({0: _plain(&"multi_projectile"), 1: _plain(&"rapid_fire")}, &"pulse")
	assert_true(loadout.rune_words.is_empty())


func test_the_word_level_is_the_lowest_level_capped_at_three() -> void:
	var mixed := _loadout({0: _plain(&"multi_projectile", 3), 1: _plain(&"rapid_fire", 2)})
	assert_eq(mixed.rune_words[0].level, 2)
	var high := _loadout({0: _plain(&"multi_projectile", 5), 1: _plain(&"rapid_fire", 5)})
	assert_eq(high.rune_words[0].level, 3)
	var tally := AbilityEffectTally.from_effects(high.effects)
	assert_eq(tally.rune_words.barrage_every, 3)


func test_word_power_raises_the_level_by_one() -> void:
	var rules := StaffRuneRules.new()
	rules.rune_word_level_bonus = 1
	var low := _loadout(
		{0: _plain(&"multi_projectile"), 1: _plain(&"rapid_fire")}, &"fireball", rules
	)
	assert_eq(low.rune_words[0].level, 2)
	var high := _loadout(
		{0: _plain(&"multi_projectile", 5), 1: _plain(&"rapid_fire", 5)}, &"fireball", rules
	)
	assert_eq(high.rune_words[0].level, 4)
	var tally := AbilityEffectTally.from_effects(high.effects)
	assert_eq(tally.rune_words.barrage_every, 2)


func test_each_rune_belongs_to_one_word_and_the_left_one_wins() -> void:
	# Abpraller → Mehrfachprojektile → Schnellfeuer: Querschläger beginnt weiter links.
	var loadout := _loadout(
		{0: _plain(&"ricochet"), 1: _plain(&"multi_projectile"), 2: _plain(&"rapid_fire")}
	)
	assert_eq(_word_ids(loadout), [&"ricochet_split"] as Array[StringName])


func test_two_words_in_five_slots() -> void:
	var rules := _five_slot_rules()
	var loadout := _loadout(
		{
			0: _plain(&"expansion"),
			1: _plain(&"lingering"),
			2: _plain(&"pulsing"),
			3: _plain(&"vortex"),
			4: _plain(&"lens"),
		},
		&"pulse",
		rules
	)
	assert_true(loadout.support_slot_count >= 5)
	assert_eq(_word_ids(loadout), [&"world_heart", &"maelstrom"] as Array[StringName])
	assert_eq(loadout.rune_words[0].slot_indices, [0, 1, 2] as Array[int])
	var tally := AbilityEffectTally.from_effects(loadout.effects)
	assert_almost_eq(tally.rune_words.ground_growth_percent_per_s, 20.0, 0.0001)
	assert_almost_eq(tally.rune_words.maelstrom_damage_bonus_percent, 30.0, 0.0001)


func test_the_same_word_counts_once() -> void:
	var loadout := _loadout(
		{
			0: _plain(&"multi_projectile"),
			1: _plain(&"rapid_fire"),
			2: _plain(&"multi_projectile"),
			3: _plain(&"rapid_fire"),
		}
	)
	assert_eq(_word_ids(loadout), [&"barrage"] as Array[StringName])


func test_rune_words_find_without_catalog_is_empty() -> void:
	assert_true(RuneWords.find([] as Array[LoadoutRune], null, 0).is_empty())
