extends GutTest

# Neu (PRD Boss-Bedingungen, Etappe 1): Ein Boss hat eine Grundform; jede zugeschaltete Bedingung
# ändert den Kampf, erhöht die Zielstärke und die Beute. Die Zahl der Bedingungen ersetzt die alte
# Stufe (1 + Zahl, höchstens 4) und bringt deren Item-Auswahl. Echter Inhalt: Gepanzert +20 %
# Beute, Wütend +20 %, Hastig +20 %, Seelenkälte +15 %, Ungeduldig +15 %, Zäh +10 %.

const ALL_IDS: Array[String] = [
	"armored", "furious", "hasty", "soul_chill", "impatient", "tenacious"
]

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _build(ids: Array[String], boss_id: String = "warlock") -> BossConditionSet:
	return BossConditionSet.create(
		PackedStringArray(ids), _content.get_boss_encounter(boss_id).tiers, _content.boss_affixes
	)


func _ids_of(condition_set: BossConditionSet) -> Array[String]:
	var ids: Array[String] = []
	for condition in condition_set.conditions:
		ids.append(condition.id)
	return ids


func test_without_conditions_the_fight_is_the_base_form() -> void:
	var base := _build([])

	assert_eq(base.tier, 1)
	assert_eq(base.loot_multiplier, 1.0)
	assert_eq(base.modifiers.target_hp_multiplier, 1.0)
	assert_eq(base.modifiers.damage_multiplier, 1.0)
	assert_eq(base.modifiers.speed_multiplier, 1.0)
	assert_eq(base.recommended_power, 150.0)


func test_conditions_change_only_what_they_say_without_tier_curves() -> void:
	var chosen := _build(["armored", "furious"])

	assert_almost_eq(chosen.modifiers.target_hp_multiplier, 1.4, 0.0001)
	assert_almost_eq(chosen.modifiers.damage_multiplier, 1.25, 0.0001)
	assert_eq(chosen.modifiers.speed_multiplier, 1.0)
	assert_almost_eq(chosen.recommended_power, 150.0 * 1.18 * 1.12, 0.001)


func test_the_loot_percents_add_up() -> void:
	assert_almost_eq(_build(["armored", "soul_chill"]).loot_multiplier, 1.35, 0.0001)
	assert_almost_eq(_build(ALL_IDS).loot_multiplier, 2.0, 0.0001)


func test_the_number_of_conditions_stands_for_the_old_tier_up_to_four() -> void:
	for count in ALL_IDS.size() + 1:
		var ids: Array[String] = ALL_IDS.slice(0, count)
		assert_eq(_build(ids).tier, mini(count + 1, 4), "%d Bedingungen" % count)


func test_unknown_doubled_and_forbidden_conditions_do_not_count() -> void:
	assert_eq(_ids_of(_build(["armored", "armored", "nope"])), ["armored"] as Array[String])
	# Der Seelenhirte halbiert die Heilung schon und heilt sich nicht an verfehlten Feuerbällen.
	var shepherd := _build(ALL_IDS, "soul_shepherd")
	assert_eq(_ids_of(shepherd), ["armored", "furious", "hasty", "impatient"] as Array[String])


func test_the_order_is_the_one_of_the_boss_not_of_the_clicks() -> void:
	assert_eq(_ids_of(_build(["hasty", "armored"])), ["armored", "hasty"] as Array[String])


func test_a_boss_without_config_has_the_neutral_set() -> void:
	var neutral := BossConditionSet.create(
		PackedStringArray(["armored"]), null, _content.boss_affixes
	)

	assert_eq(neutral.tier, 1)
	assert_eq(neutral.conditions.size(), 0)
	assert_eq(neutral.loot_multiplier, 1.0)


func test_conditions_are_open_after_the_first_win() -> void:
	assert_false(BossConditionSet.is_unlocked(BossRecord.create_empty()))
	assert_true(
		BossConditionSet.is_unlocked(
			BossRecord.add_result(BossRecord.create_empty(), true, 1000, 1, "test")
		)
	)


func test_after_a_restart_in_the_profile_they_are_locked_again() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(3, 2, 1000, 1, "test", 4)
	}

	var restarted := BossRecord.without_cleared_tiers(records)

	assert_eq(restarted["warlock"].wins, 2, "die Statistik bleibt")
	assert_false(BossConditionSet.is_unlocked(restarted["warlock"]))


func test_a_bonus_raises_the_rune_chance() -> void:
	var catalog := _content.runes
	var runs := 4000
	var plain := 0
	var raised := 0
	for run in runs:
		plain += int(not RuneDrop.roll_boss(1, catalog, LootFixture.seeded(run)).is_empty())
		raised += int(not RuneDrop.roll_boss(1, catalog, LootFixture.seeded(run), 2.0).is_empty())

	assert_almost_eq(float(plain) / runs, catalog.drops.boss_chance, 0.03)
	assert_almost_eq(float(raised) / runs, minf(catalog.drops.boss_chance * 2.0, 1.0), 0.03)


func test_a_bonus_raises_the_unique_chance() -> void:
	var unique := UniqueFind.list_for_boss("warlock", _content)[0]
	var multiplier := 0.5 / unique.unique.drop_chance
	var finds := 0
	for run in 400:
		var pity := PityState.create(_content.dungeon.pity_rules)
		var drop := UniqueFind.roll_one(
			unique, 4, _content, pity, LootFixture.seeded(run), multiplier
		)
		finds += int(drop != null)

	assert_almost_eq(finds / 400.0, 0.5, 0.08)
