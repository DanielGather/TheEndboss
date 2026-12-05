extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.3, Etappe 13): der Katalog der zehn Runenwörter. Folgen
# und Werte der Stufe 1 aus der Tabelle 6.3; Stufen 1 bis 4 (Wortgewalt hebt Stufe 3 um eins).

var _runes: RuneCatalog
var _words: RuneWordCatalog


func before_all() -> void:
	_runes = SaveFixture.load_content().runes
	_words = _runes.words


func test_the_catalog_loads_and_is_valid() -> void:
	assert_not_null(_words)
	assert_eq(_words.validate(_runes), [] as Array[String])
	assert_eq(_runes.validate(), [] as Array[String])
	assert_eq(_words.max_word_level, 3)
	assert_eq(_words.level_count, 4)


func test_the_ten_words_and_their_rune_sequences() -> void:
	var expected: Dictionary[StringName, Array] = {
		&"barrage": [&"multi_projectile", &"rapid_fire"],
		&"sun_wheel": [&"fire_ring", &"swift_projectiles"],
		&"hunter": [&"seeking", &"pierce"],
		&"ricochet_split": [&"ricochet", &"multi_projectile"],
		&"winter_grave": [&"frost_conversion", &"burst"],
		&"storm_cell": [&"lightning_conversion", &"pierce"],
		&"ball_lightning": [&"surge", &"fork_strike"],
		&"heart_fire": [&"blood_magic", &"heavy_ember"],
		&"maelstrom": [&"vortex", &"lens"],
		&"world_heart": [&"expansion", &"lingering", &"pulsing"],
	}
	assert_eq(_words.words.size(), expected.size())
	for word_id in expected:
		var word := _words.get_word(word_id)
		assert_not_null(word, String(word_id))
		assert_eq(Array(word.rune_ids), expected[word_id], String(word_id))


func test_names_of_the_prd() -> void:
	var names: Array[String] = []
	for word in _words.words:
		names.append(word.display_name)
	assert_eq(
		names,
		(
			[
				"Sperrfeuer",
				"Sonnenrad",
				"Jägerinstinkt",
				"Querschläger",
				"Wintergrab",
				"Gewitterzelle",
				"Kugelblitz",
				"Herzfeuer",
				"Mahlstrom",
				"Weltenherz",
			]
			as Array[String]
		)
	)


func test_each_word_has_its_own_accent_color() -> void:
	var colors: Array[Color] = []
	for word in _words.words:
		assert_false(colors.has(word.accent_color), word.display_name)
		colors.append(word.accent_color)


func test_descriptions_do_not_give_away_the_rune_sequence() -> void:
	# F4: Wörter findet man nur durch Ausprobieren und Runentafeln.
	for word in _words.words:
		for rune_id in word.rune_ids:
			var rune_name := _runes.get_support_rune(rune_id).display_name
			assert_false(word.description.contains(rune_name), "%s nennt %s" % [word.id, rune_name])


func test_level_one_values_of_the_prd() -> void:
	var barrage := _words.get_word(&"barrage").get_effect(1) as BarrageWordEffect
	assert_eq(barrage.every_nth_cast, 5)
	assert_eq(barrage.projectile_factor, 2)
	var hunter := _words.get_word(&"hunter").get_effect(1) as HunterWordEffect
	assert_almost_eq(hunter.damage_percent_per_pierce, 10.0, 0.0001)
	var split := _words.get_word(&"ricochet_split").get_effect(1) as SplitBounceWordEffect
	assert_eq(split.extra_copies, 1)
	var winter := _words.get_word(&"winter_grave").get_effect(1) as WinterGraveWordEffect
	assert_almost_eq(winter.chill_points, 30.0, 0.0001)
	var storm := _words.get_word(&"storm_cell").get_effect(1) as StormCellWordEffect
	assert_almost_eq(storm.damage_percent, 50.0, 0.0001)
	assert_eq(storm.max_per_second, 4)
	var ball := _words.get_word(&"ball_lightning").get_effect(1) as BallLightningWordEffect
	assert_almost_eq(ball.radius_px, 80.0, 0.0001)
	var heart := _words.get_word(&"heart_fire").get_effect(1) as HeartFireWordEffect
	assert_almost_eq(heart.life_threshold_percent, 90.0, 0.0001)
	assert_almost_eq(heart.damage_bonus_percent, 20.0, 0.0001)
	assert_almost_eq(heart.cast_life_cost_percent, 1.0, 0.0001)
	var maelstrom := _words.get_word(&"maelstrom").get_effect(1) as MaelstromWordEffect
	assert_almost_eq(maelstrom.damage_bonus_percent, 30.0, 0.0001)
	assert_almost_eq(maelstrom.inner_share, 0.5, 0.0001)
	var world := _words.get_word(&"world_heart").get_effect(1) as WorldHeartWordEffect
	assert_almost_eq(world.growth_percent_per_s, 20.0, 0.0001)
	assert_true(_words.get_word(&"sun_wheel").get_effect(1) is SunWheelWordEffect)


func test_higher_levels_are_stronger() -> void:
	var hunter := _words.get_word(&"hunter")
	for level in range(2, _words.level_count + 1):
		var lower := hunter.get_effect(level - 1) as HunterWordEffect
		var higher := hunter.get_effect(level) as HunterWordEffect
		assert_gt(higher.damage_percent_per_pierce, lower.damage_percent_per_pierce)
	var barrage := _words.get_word(&"barrage")
	assert_lt(
		(barrage.get_effect(4) as BarrageWordEffect).every_nth_cast,
		(barrage.get_effect(1) as BarrageWordEffect).every_nth_cast
	)
	assert_eq(barrage.get_effect(9), barrage.get_effect(4), "über der letzten Stufe die letzte")


func test_every_level_has_a_strength_text() -> void:
	var texts := UpgradeStrengthTexts.new()
	for word in _words.words:
		for level in range(1, _words.level_count + 1):
			var text := word.get_effect(level).describe_strength(texts)
			assert_false(text.is_empty(), "%s Stufe %d" % [word.id, level])
			assert_false(text.contains("{"), "%s Stufe %d: %s" % [word.id, level, text])


func test_validate_finds_broken_words() -> void:
	var broken := _words.duplicate(true) as RuneWordCatalog
	broken.words[0].rune_ids = [&"no_such_rune"] as Array[StringName]
	broken.words[1].effects_by_level = [] as Array[RuneWordEffect]
	broken.words[2].rune_ids = broken.words[3].rune_ids.duplicate()
	var problems := broken.validate(_runes)
	assert_true(problems.size() >= 4, str(problems))
	var text := "\n".join(problems)
	assert_string_contains(text, "no_such_rune")
	assert_string_contains(text, "mindestens zwei")
	assert_string_contains(text, "effects_by_level braucht 4")
	assert_string_contains(text, "doppelt")


func test_word_effects_check_their_values() -> void:
	var barrage := BarrageWordEffect.new()
	barrage.every_nth_cast = 1
	assert_false(barrage.validate().is_empty())
	var winter := WinterGraveWordEffect.new()
	winter.strength_format = "x"
	winter.chill_points = 0.0
	assert_false(winter.validate().is_empty())
	var heart := HeartFireWordEffect.new()
	heart.strength_format = "x"
	assert_eq(heart.validate(), [] as Array[String])
	heart.life_threshold_percent = 120.0
	assert_false(heart.validate().is_empty())
