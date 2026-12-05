extends GutTest

# PRD_Relikte_Katalog 4 und 12, Etappe 1: Gezinkte Karte (legendäre Karte spätestens auf Level w1,
# nur einmal, nicht vor `legendary_min_player_level`), Vorbestimmung (Upgrades auf Stufe 1 zu
# Laufbeginn, das Limit der Fähigkeitsplätze gilt) und Bannring (+Verbannungen).

const CATALOG_PATH: String = "res://src/config/relics/relic_catalog.tres"

var _catalog: RelicCatalog
var _content: DungeonContent


func before_each() -> void:
	_catalog = load(CATALOG_PATH) as RelicCatalog
	_content = (load("res://src/config/game_content.tres") as GameContent).dungeon


func _modifiers_of(relic_id: String, t: float = 1.0) -> RunModifiers:
	var relic := _catalog.get_relic(relic_id)
	var rolls := PackedFloat32Array()
	for roll_def in relic.rolls:
		rolls.append(t)
	var modifiers := RunModifiers.create_neutral()
	(
		RelicEffectSet
		. build([ActiveRelic.create(relic, rolls, "item", true)] as Array[ActiveRelic])
		. apply_to(modifiers)
	)
	return modifiers


# Wunsch von Daniel, 05.12.2026: Der Bannring würfelt 1 oder 2; sein Text passt zu beiden Zahlen.
func test_the_banish_ring_reads_right_for_one_and_two() -> void:
	var ring := _catalog.get_relic("bannring")

	assert_eq(ring.describe(PackedFloat32Array([0.0])), "Verbannungen in jedem Lauf +1.")
	assert_eq(ring.describe(PackedFloat32Array([1.0])), "Verbannungen in jedem Lauf +2.")
	assert_eq(ring.describe_short(PackedFloat32Array([0.0])), "Verbannungen +1")
	assert_eq(ring.describe_short(PackedFloat32Array([1.0])), "Verbannungen +2")


func test_the_card_relics_of_the_prd() -> void:
	assert_eq(_catalog.validate(), [] as Array[String])
	assert_eq(
		_catalog.get_relic("gezinkte_karte").describe(PackedFloat32Array([1.0])),
		"Spätestens beim Level-up auf Level 8 bekommst du eine legendäre Karte angeboten."
	)
	assert_eq(_modifiers_of("gezinkte_karte", 0.0).guaranteed_legendary_by_level, 12)
	assert_eq(_modifiers_of("bannring", 1.0).extra_banishes, 2)
	assert_eq(
		_modifiers_of("vorbestimmung_feuerwelle").start_upgrades, ["fire_wave"] as Array[String]
	)


func test_the_marked_card_forces_a_legendary_once() -> void:
	var options: Array[AbilityUpgradeOption] = []
	for index in 6:
		options.append(UpgradeRollFixture.option("common_%d" % index))
	options.append(UpgradeRollFixture.option("phoenix", UpgradeRarity.Rarity.LEGENDARY))
	var pool := UpgradePoolConfig.new()
	pool.legendary_min_player_level = 1
	pool.pity_after_level_ups = 0
	var state := UpgradeRollFixture.state_for(options)
	state.guaranteed_legendary_by_level = 3
	state.player_level = 3

	var cards := UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, options, pool, UpgradeRollFixture.seeded(1))
	)

	assert_has(cards, "phoenix")
	assert_true(state.has_offered_legendary)
	assert_false(UpgradeRoller._is_marked_card_due(state), "nur einmal je Lauf")


func test_start_upgrades_respect_the_ability_slots() -> void:
	var pool := _content.upgrade_pool.duplicate() as UpgradePoolConfig
	pool.max_active_abilities = 2
	var state := RunUpgradeState.new()
	state.configure(_content.abilities.upgrades, _content.abilities.get_ability_tags())
	var ids: Array[String] = ["fire_wave", "flame_cloak", "spark_souls"]

	var picked := StartUpgrades.pick(ids, state, _content.abilities, pool)

	var picked_ids: Array[String] = []
	for option in picked:
		picked_ids.append(option.id)
	assert_eq(
		picked_ids, ["fire_wave", "spark_souls"] as Array[String], "Flammenmantel passt nicht"
	)
