extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.1, Etappe 7): ab und zu 100 Gold in Truhen, Bronze 5 %, Silber
# 10 %, Gold 20 %.

const CONFIG_DIRECTORY: String = "res://src/config/loot"
const ROLLS: int = 4000

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func test_all_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ChestGoldConfig)
	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as ChestGoldConfig).validate(), [] as Array[String])
	assert_not_null(_content.dungeon.chests.gold)
	var broken := ChestGoldConfig.new()
	broken.gold_amount = 0
	broken.gold_chance = 2.0
	assert_eq(broken.validate().size(), 3)


func test_each_tier_has_its_chance() -> void:
	var config := _content.dungeon.chests.gold
	var expected: Dictionary[ChestTier.Tier, float] = {
		ChestTier.Tier.BRONZE: 0.05, ChestTier.Tier.SILVER: 0.1, ChestTier.Tier.GOLD: 0.2
	}
	for tier in expected:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var hits := 0
		for roll_index in ROLLS:
			var gold := ChestRoller.roll_gold(tier, config, rng)
			if gold not in [0, 100]:
				fail_test("unerwartet: %d" % gold)
			if gold > 0:
				hits += 1
		assert_almost_eq(float(hits) / ROLLS, expected[tier], 0.02)


func test_without_config_there_is_no_gold_but_still_one_roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var other := RandomNumberGenerator.new()
	other.seed = 3
	other.randf()

	assert_eq(ChestRoller.roll_gold(ChestTier.Tier.GOLD, null, rng), 0)

	assert_eq(rng.randf(), other.randf())


func test_only_collected_chests_count() -> void:
	var chest_log := ChestRunLog.new()
	var nothing: Array[RolledItemDrop] = []
	chest_log.collected.append(RolledChest.create(ChestTier.Tier.GOLD, nothing, 100))
	chest_log.collected.append(RolledChest.create(ChestTier.Tier.BRONZE, nothing))
	chest_log.collected.append(RolledChest.create(ChestTier.Tier.SILVER, nothing, 100))
	chest_log.lost_count = 2

	assert_eq(chest_log.get_gold_amount(), 200)


func test_the_rules_name_the_chance_of_each_tier() -> void:
	var dungeon_content := _content.dungeon
	var dungeon: DungeonDef = null
	for listed in dungeon_content.get_dungeons_sorted():
		if ChestInfoBuilder.has_chests(dungeon_content.chests, listed):
			dungeon = listed
	var texts: Array[String] = []
	for section in ChestInfoBuilder.build(_content, dungeon, 1, dungeon_content.info_ui):
		for line in section.lines:
			texts.append(line.text)
	for percent: String in ["5", "10", "20"]:
		assert_has(texts, "Mit %s %% liegen 100 Gold dabei." % percent)
