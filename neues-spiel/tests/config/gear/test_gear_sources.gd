extends GutTest
## Woher Ausrüstung kommt (PRD Item-Affixe 4.5 und 4.6): `GearSourceDef` (Tier-Fenster je Stufe und
## wo Stückzahl-Affixe fallen) und `GearDropConfig` (Fundchancen eines Dungeons). Oben gebaute
## Instanzen, darunter die echten Werte von Krypta, Friedhof, Warlock und Deathknight, von Hand aus
## dem PRD.

const CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(CONTENT_PATH) as GameContent


func _window(from_tier: int, best_tier: int, worst_tier: int) -> GearTierWindowDef:
	var window := GearTierWindowDef.new()
	window.from_tier = from_tier
	window.best_tier = best_tier
	window.worst_tier = worst_tier
	return window


func _gate(affix_id: StringName, from_tier: int) -> GearCountAffixGate:
	var gate := GearCountAffixGate.new()
	gate.affix_id = affix_id
	gate.from_tier = from_tier
	return gate


## Fenster wie im Friedhof: ab 1 T4, ab 3 T4–T3, ab 6 T4–T2.
func _source() -> GearSourceDef:
	var source := GearSourceDef.new()
	source.windows = [_window(1, 4, 4), _window(3, 3, 4), _window(6, 2, 4)]
	source.count_affix_gates = [_gate(&"extra_pierce", 1), _gate(&"extra_projectile", 6)]
	return source


func _drop_config() -> GearDropConfig:
	var config := GearDropConfig.new()
	config.source = _source()
	var piece := GearPieceWeight.new()
	piece.item_id = "gear_head"
	config.pieces = [piece]
	config.normal_chance_percent = 0.02
	config.elite_chance_percent = 1.5
	return config


func _window_text(source: GearSourceDef, tier: int) -> String:
	var window := source.get_window(tier)
	return "T%d–T%d" % [window.worst_tier, window.best_tier]


func test_the_window_of_a_tier_is_the_last_one_that_has_begun() -> void:
	var source := _source()

	assert_eq(_window_text(source, 1), "T4–T4")
	assert_eq(_window_text(source, 2), "T4–T4")
	assert_eq(_window_text(source, 3), "T4–T3")
	assert_eq(_window_text(source, 5), "T4–T3")
	assert_eq(_window_text(source, 6), "T4–T2")
	assert_eq(_window_text(source, 99), "T4–T2")


func test_the_best_and_worst_tier_of_a_source_follow_from_its_windows() -> void:
	var source := _source()

	assert_eq(source.get_best_tier(), 2)
	assert_eq(source.get_worst_tier(), 4)


func test_a_count_affix_falls_only_from_its_tier_on_and_only_if_listed() -> void:
	var source := _source()

	assert_true(source.allows_count_affix(&"extra_pierce", 1))
	assert_false(source.allows_count_affix(&"extra_projectile", 5))
	assert_true(source.allows_count_affix(&"extra_projectile", 6))
	assert_false(source.allows_count_affix(&"extra_chain_jump", 50), "nicht gelistet")
	var listed: Array[StringName] = [&"extra_pierce", &"extra_projectile"]
	assert_eq(source.get_count_affix_ids(), listed)


func test_a_valid_source_has_no_problems() -> void:
	assert_eq(_source().validate(), [] as Array[String])


func test_a_source_needs_windows_starting_at_tier_one_in_ascending_order() -> void:
	var empty := GearSourceDef.new()
	assert_has(empty.validate(), "windows darf nicht leer sein.")

	var late := _source()
	late.windows[0].from_tier = 2
	assert_has(late.validate(), "Das erste Fenster muss bei Stufe 1 beginnen (beginnt bei 2).")

	var unordered := _source()
	unordered.windows[2].from_tier = 3
	assert_has(unordered.validate(), "windows[2]: from_tier (3) muss über dem vorigen (3) liegen.")


func test_a_gate_needs_an_affix_and_a_tier() -> void:
	assert_has(_gate(&"", 1).validate(), "affix_id darf nicht leer sein.")
	assert_has(_gate(&"extra_pierce", 0).validate(), "from_tier muss mindestens 1 sein (ist 0).")


func test_a_valid_drop_config_has_no_problems() -> void:
	assert_eq(_drop_config().validate(), [] as Array[String])


func test_a_drop_config_needs_a_source_pieces_and_chances_in_percent() -> void:
	var config := _drop_config()
	config.source = null
	config.pieces = []
	config.elite_chance_percent = 150.0
	config.bronze_chest_count = -1

	var problems := config.validate()

	assert_has(problems, "source fehlt.")
	assert_has(problems, "pieces darf nicht leer sein.")
	assert_has(problems, "elite_chance_percent muss zwischen 0.0 und 100.0 liegen (ist 150.0).")
	assert_has(problems, "bronze_chest_count darf nicht negativ sein (ist -1).")


func test_staff_drops_need_an_item_a_tier_and_a_share() -> void:
	var config := _drop_config()
	var staff := GearStaffDropDef.new()
	staff.from_tier = 0
	config.staffs = [staff]
	config.staff_share_percent = 0.0

	var problems := config.validate()

	assert_has(problems, "staffs[0]: item_id darf nicht leer sein.")
	assert_has(problems, "staffs[0]: from_tier muss mindestens 1 sein (ist 0).")
	assert_has(problems, "Mit Stäben muss staff_share_percent über 0 liegen.")


# --- Die echten Quellen ---


func _dungeon_gear(dungeon_id: String) -> GearDropConfig:
	return content.dungeon.get_dungeon(dungeon_id).loot.gear


func _boss_source(boss_id: String) -> GearSourceDef:
	for table in content.boss_loot_tables:
		if table.boss_id == boss_id:
			return table.gear_source
	return null


func test_both_dungeons_and_both_bosses_with_item_loot_have_a_source() -> void:
	assert_not_null(_dungeon_gear("crypt"), "Krypta")
	assert_not_null(_dungeon_gear("graveyard"), "Friedhof")
	assert_not_null(_boss_source("warlock"), "Warlock")
	assert_not_null(_boss_source("deathknight"), "Deathknight")


## Breite Fenster ab Stufe 1 (Daniel 08.12.): höhere Stufen machen bessere Tiers wahrscheinlicher.
## Gewichte vom schlechtesten zum besten Tier.
func _weights(source: GearSourceDef, tier: int) -> Array[float]:
	return source.get_window(tier).get_tier_weights(0.5)


func test_the_crypt_gives_t6_to_t4_from_stage_one_and_better_ones_later() -> void:
	var source := _dungeon_gear("crypt").source

	for tier: int in [1, 2, 3, 5, 6, 9, 10, 50]:
		assert_eq(_window_text(source, tier), "T6–T4", "Krypta Stufe %d" % tier)
	assert_eq(_weights(source, 1), [4.0, 2.0, 1.0] as Array[float])
	assert_eq(_weights(source, 2), [4.0, 2.0, 1.0] as Array[float])
	assert_eq(_weights(source, 3), [3.0, 2.0, 1.0] as Array[float])
	assert_eq(_weights(source, 6), [1.0, 1.0, 1.0] as Array[float])
	assert_eq(_weights(source, 10), [1.0, 2.0, 2.0] as Array[float])


func test_the_graveyard_gives_t4_to_t1_from_stage_one_and_better_ones_later() -> void:
	var source := _dungeon_gear("graveyard").source

	for tier: int in [1, 3, 6, 10, 14, 15, 50]:
		assert_eq(_window_text(source, tier), "T4–T1", "Friedhof Stufe %d" % tier)
	assert_eq(_weights(source, 1), [8.0, 4.0, 2.0, 1.0] as Array[float])
	assert_eq(_weights(source, 3), [4.0, 3.0, 2.0, 1.0] as Array[float])
	assert_eq(_weights(source, 6), [2.0, 2.0, 2.0, 1.0] as Array[float])
	assert_eq(_weights(source, 10), [1.0, 2.0, 2.0, 2.0] as Array[float])
	assert_eq(_weights(source, 15), [1.0, 1.0, 2.0, 2.0] as Array[float])


func test_the_crypt_never_beats_t4_and_the_graveyard_never_falls_below_it() -> void:
	var crypt := _dungeon_gear("crypt").source
	var graveyard := _dungeon_gear("graveyard").source

	for tier in range(1, 101):
		assert_gte(crypt.get_window(tier).best_tier, 4, "Krypta Stufe %d" % tier)
		assert_lte(graveyard.get_window(tier).worst_tier, 4, "Friedhof Stufe %d" % tier)
	assert_eq(crypt.get_best_tier(), 4)
	assert_eq(graveyard.get_best_tier(), 1)


func test_the_bosses_give_their_windows_by_boss_tier() -> void:
	var warlock := _boss_source("warlock")
	var deathknight := _boss_source("deathknight")

	assert_eq(_window_text(warlock, 1), "T5–T4")
	assert_eq(_window_text(warlock, 2), "T5–T4")
	assert_eq(_window_text(warlock, 3), "T4–T3")
	assert_eq(_window_text(warlock, 4), "T4–T3")
	assert_eq(_window_text(deathknight, 1), "T3–T2")
	assert_eq(_window_text(deathknight, 3), "T2–T1")
	assert_eq(warlock.get_best_tier(), 3)
	assert_eq(deathknight.get_best_tier(), 1)


func test_count_affixes_fall_in_the_graveyard_and_at_bosses_but_not_in_the_crypt() -> void:
	var crypt := _dungeon_gear("crypt").source
	var graveyard := _dungeon_gear("graveyard").source
	var no_ids: Array[StringName] = []

	assert_eq(crypt.get_count_affix_ids(), no_ids)
	assert_true(graveyard.allows_count_affix(&"extra_pierce", 1))
	assert_true(graveyard.allows_count_affix(&"extra_chain_jump", 1))
	assert_false(graveyard.allows_count_affix(&"extra_projectile", 5))
	assert_true(graveyard.allows_count_affix(&"extra_projectile", 6))
	assert_true(_boss_source("warlock").allows_count_affix(&"extra_pierce", 1))
	assert_true(_boss_source("warlock").allows_count_affix(&"extra_chain_jump", 1))
	assert_false(_boss_source("warlock").allows_count_affix(&"extra_projectile", 4))
	assert_true(_boss_source("deathknight").allows_count_affix(&"extra_projectile", 1))


func test_the_find_chances_are_those_measured_in_stage_zero() -> void:
	for dungeon_id: String in ["crypt", "graveyard"]:
		var gear := _dungeon_gear(dungeon_id)

		assert_eq(gear.normal_chance_percent, 0.02, dungeon_id)
		assert_eq(gear.elite_chance_percent, 1.5, dungeon_id)
		assert_eq(gear.bronze_chest_chance_percent, 35.0, dungeon_id)
		assert_eq(gear.bronze_chest_count, 1, dungeon_id)
		assert_eq(gear.silver_chest_count, 1, dungeon_id)
		assert_eq(gear.gold_chest_count, 2, dungeon_id)
		assert_eq(gear.goblin_count, 1, dungeon_id)
		assert_eq(gear.staff_share_percent, 10.0, dungeon_id)


func test_both_dungeons_drop_the_eight_neutral_pieces_with_equal_weight() -> void:
	var expected: Array[String] = [
		"gear_head",
		"gear_chest",
		"gear_shoulders",
		"gear_legs",
		"gear_hands",
		"gear_feet",
		"gear_neck",
		"gear_ring",
	]
	for dungeon_id: String in ["crypt", "graveyard"]:
		var ids: Array[String] = []
		for piece in _dungeon_gear(dungeon_id).pieces:
			ids.append(piece.item_id)
			assert_eq(piece.weight, 1.0, piece.item_id)

		assert_eq(ids, expected, dungeon_id)


func test_the_copper_staff_falls_in_the_crypt_and_the_iron_staffs_in_the_graveyard() -> void:
	var crypt := _dungeon_gear("crypt").staffs
	var graveyard := _dungeon_gear("graveyard").staffs

	assert_eq(crypt.size(), 1)
	assert_eq(crypt[0].item_id, "copper_staff")
	assert_eq(crypt[0].from_tier, 1)
	assert_eq(graveyard.size(), 2)
	assert_eq(graveyard[0].item_id, "iron_staff_resonance")
	assert_eq(graveyard[0].from_tier, 1)
	assert_eq(graveyard[1].item_id, "iron_staff_volley")
	assert_eq(graveyard[1].from_tier, 5)
