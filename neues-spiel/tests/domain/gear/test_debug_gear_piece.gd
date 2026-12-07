extends GutTest
## Item-Umbau Teil 1, Etappe 11: Das Dev-Werkzeug baut ein Stück mit genau den gewählten Werten
## (`DebugGearPiece.plan`): Grundwert und zwei Affixe aus dem Pool der Item-Art, je mit Tier und
## Wurf, und eine Sockelzahl. Erwartet aus `gear_affix_config.tres`: Helm (gear_head) Grundwert
## Leben oder Barriere, Affixe u. a. Feuerschaden und Lebensregeneration; Handschuhe (gear_hands)
## mit den Stückzahl-Affixen Durchschlag und Zusätzliches Geschoss. `socket_config.tres`: Kopf hat
## Sockel, höchstens 4; Brust hat keine. Der Helm stammt aus der Krypta.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _place(affix_id: StringName, tier: int, roll_t: float) -> RolledAffix:
	return RolledAffix.create(affix_id, tier, roll_t)


func _plan_head(
	base: RolledAffix, affixes: Array[RolledAffix], socket_count: int = 0, item_id := "gear_head"
) -> Outcome:
	return DebugGearPiece.plan(item_id, base, affixes, socket_count, _content)


func _assert_rejected(outcome: Outcome) -> void:
	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GEAR_DEBUG_INVALID_PIECE)
	assert_false(outcome.message.is_empty())


func test_a_valid_piece_carries_exactly_the_chosen_values() -> void:
	var outcome := _plan_head(
		_place(&"life", 1, 1.0), [_place(&"fire_damage", 3, 0.25), _place(&"life_regen", 6, 0.0)], 2
	)

	assert_true(outcome.is_ok, outcome.message)
	var piece := (outcome as DebugGearPiece).item_affixes
	assert_eq(
		piece.to_dict(),
		{
			"base": {"affix": "life", "tier": 1, "t": 1.0},
			"affixes":
			[
				{"affix": "fire_damage", "tier": 3, "t": 0.25},
				{"affix": "life_regen", "tier": 6, "t": 0.0},
			],
			"sockets": 2,
			"origin": "crypt",
			"corrupted": false,
		}
	)


func test_count_affixes_have_no_tier() -> void:
	var outcome := _plan_head(
		_place(&"attack_damage", 2, 0.5),
		[_place(&"extra_pierce", RolledAffix.NO_TIER, 0.0), _place(&"crit_chance", 4, 0.5)],
		0,
		"gear_hands"
	)
	assert_true(outcome.is_ok, outcome.message)

	_assert_rejected(
		_plan_head(
			_place(&"attack_damage", 2, 0.5),
			[_place(&"extra_pierce", 3, 0.0), _place(&"crit_chance", 4, 0.5)],
			0,
			"gear_hands"
		)
	)
	_assert_rejected(
		_plan_head(
			_place(&"life", RolledAffix.NO_TIER, 0.0),
			[_place(&"fire_damage", 3, 0.5), _place(&"life_regen", 6, 0.5)]
		)
	)


func test_the_base_must_be_a_base_value_of_the_pool() -> void:
	_assert_rejected(
		_plan_head(
			_place(&"fire_damage", 3, 0.5),
			[_place(&"area_damage", 3, 0.5), _place(&"life_regen", 6, 0.5)]
		)
	)


func test_affixes_must_be_in_the_pool_distinct_and_not_the_base() -> void:
	var base := _place(&"life", 2, 0.5)
	_assert_rejected(
		_plan_head(base, [_place(&"crit_chance", 3, 0.5), _place(&"life_regen", 6, 0.5)])
	)
	_assert_rejected(
		_plan_head(base, [_place(&"fire_damage", 3, 0.5), _place(&"fire_damage", 6, 0.5)])
	)
	_assert_rejected(_plan_head(base, [_place(&"life", 3, 0.5), _place(&"life_regen", 6, 0.5)]))


func test_a_piece_has_exactly_two_affixes() -> void:
	_assert_rejected(_plan_head(_place(&"life", 2, 0.5), [_place(&"fire_damage", 3, 0.5)]))


func test_sockets_only_on_socket_slots_and_up_to_the_maximum() -> void:
	var affixes: Array[RolledAffix] = [
		_place(&"fire_damage", 3, 0.5), _place(&"life_regen", 6, 0.5)
	]
	assert_true(_plan_head(_place(&"life", 2, 0.5), affixes, 4).is_ok)
	_assert_rejected(_plan_head(_place(&"life", 2, 0.5), affixes, 5))
	_assert_rejected(_plan_head(_place(&"life", 2, 0.5), affixes, -1))
	_assert_rejected(
		_plan_head(
			_place(&"life", 2, 0.5),
			[_place(&"barrier", 3, 0.5), _place(&"lifesteal", 6, 0.5)],
			1,
			"gear_chest"
		)
	)


func test_staffs_frames_and_unknown_items_are_rejected() -> void:
	var affixes: Array[RolledAffix] = [
		_place(&"fire_damage", 3, 0.5), _place(&"life_regen", 6, 0.5)
	]
	for item_id: String in ["novice_staff", "copper_setting_frame", "no_such_item"]:
		_assert_rejected(_plan_head(_place(&"life", 2, 0.5), affixes, 0, item_id))
