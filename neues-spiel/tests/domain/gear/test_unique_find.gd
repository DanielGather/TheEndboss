extends GutTest

# Item-Umbau Teil 3, Etappe 7 (PRD Boss-Ressourcen und Unikate 5.5): der Fund eines Unikats nach
# einem Sieg. Erwartet von Hand aus den Configs:
# - Glutträger beim Warlock, Splitterhandschuhe beim Deathknight, nur auf Stufe 4.
# - 2 % je Sieg (`UniqueItemDef.drop_chance`).
# - Pech-Ausgleich je Unikat (Schlüssel = Item-ID, `pity_rules.tres`): guarantee_after 39, also
#   ist nach 39 Siegen ohne Fund der 40. garantiert. Ein Fund setzt auf 0.
# - Stufen 1–3: kein Wurf, der Zufall bleibt unberührt, der Zähler auch.

const BEARER: String = "unique_ember_bearer"
const GLOVES: String = "unique_splinter_gloves"
const GUARANTEE_AFTER: int = 39

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _pity(misses: Dictionary[String, int] = {}) -> PityState:
	return PityState.create(content.dungeon.pity_rules, misses)


## Eine Kopie des Unikats mit einer anderen Chance (0 = nur der Pech-Ausgleich findet es).
func _with_chance(item_id: String, chance: float) -> GridEquipmentItemDef:
	var copy := (content.get_item(item_id) as GridEquipmentItemDef).duplicate(true)
	copy.unique.drop_chance = chance
	return copy


func test_each_unique_has_two_percent_and_a_lasting_pity_rule() -> void:
	for item_id: String in [BEARER, GLOVES]:
		var equipment := content.get_item(item_id) as GridEquipmentItemDef
		var rule := content.dungeon.pity_rules.find_rule(item_id)

		assert_eq(equipment.unique.drop_chance, 0.02, item_id)
		assert_not_null(rule, item_id)
		assert_eq(rule.guarantee_after, GUARANTEE_AFTER, item_id)
		assert_true(rule.persistent, item_id)


func test_each_boss_has_its_own_unique() -> void:
	assert_eq(_ids(UniqueFind.list_for_boss("warlock", content)), [BEARER] as Array[String])
	assert_eq(_ids(UniqueFind.list_for_boss("deathknight", content)), [GLOVES] as Array[String])
	assert_eq(UniqueFind.list_for_boss("soul_shepherd", content).size(), 0)


func test_tiers_one_to_three_find_nothing_and_leave_rng_and_counter_alone() -> void:
	for tier: int in [1, 2, 3]:
		var rng := _rng(7)
		var state_before := rng.state
		var pity := _pity({BEARER: GUARANTEE_AFTER})

		var drops := UniqueFind.roll("warlock", tier, content, pity, rng)

		assert_eq(drops.size(), 0, "Stufe %d" % tier)
		assert_eq(rng.state, state_before, "Stufe %d" % tier)
		assert_eq(pity.get_misses(BEARER), GUARANTEE_AFTER, "Stufe %d" % tier)


func test_a_miss_counts_up() -> void:
	var pity := _pity({BEARER: 5})

	var drop := UniqueFind.roll_one(_with_chance(BEARER, 0.0), 4, content, pity, _rng(1))

	assert_null(drop)
	assert_eq(pity.get_misses(BEARER), 6)


func test_a_find_resets_the_counter() -> void:
	var pity := _pity({BEARER: 17})

	var drop := UniqueFind.roll_one(_with_chance(BEARER, 1.0), 4, content, pity, _rng(1))

	assert_not_null(drop)
	assert_eq(pity.get_misses(BEARER), 0)


func test_the_fortieth_win_without_a_find_is_guaranteed() -> void:
	var never := _with_chance(BEARER, 0.0)
	var pity := _pity()
	var rng := _rng(3)
	for win in GUARANTEE_AFTER:
		assert_null(UniqueFind.roll_one(never, 4, content, pity, rng), "Sieg %d" % (win + 1))
	assert_eq(pity.get_misses(BEARER), GUARANTEE_AFTER)

	var fortieth := UniqueFind.roll_one(never, 4, content, pity, rng)

	assert_not_null(fortieth, "der 40. Sieg")
	assert_eq(fortieth.item_id, BEARER)
	assert_eq(pity.get_misses(BEARER), 0)


func test_about_two_percent_of_the_wins_find_it() -> void:
	var wins := 5000
	var finds := 0
	for seed_value in wins:
		finds += UniqueFind.roll("warlock", 4, content, _pity(), _rng(seed_value)).size()

	# 2 % von 5000 = 100; die Streuung ist etwa ±10, die Grenze lässt ±4 davon.
	assert_between(finds, 60, 140)


func test_the_found_pieces_come_from_their_boss() -> void:
	var due: Dictionary[String, int] = {BEARER: GUARANTEE_AFTER, GLOVES: GUARANTEE_AFTER}

	var bearer := UniqueFind.roll("warlock", 4, content, _pity(due), _rng(11))
	var gloves := UniqueFind.roll("deathknight", 4, content, _pity(due), _rng(11))

	assert_eq(bearer.size(), 1)
	assert_eq(bearer[0].item_id, BEARER)
	assert_eq(bearer[0].affixes.origin_id, "warlock")
	assert_eq(gloves.size(), 1)
	assert_eq(gloves[0].item_id, GLOVES)
	assert_eq(gloves[0].affixes.origin_id, "deathknight")


func test_one_counter_does_not_move_the_other() -> void:
	var pity := _pity({GLOVES: 12})

	UniqueFind.roll_one(_with_chance(BEARER, 0.0), 4, content, pity, _rng(1))

	assert_eq(pity.get_misses(GLOVES), 12)
	assert_eq(pity.get_misses(BEARER), 1)


func test_a_broken_chance_is_refused() -> void:
	var broken := _with_chance(BEARER, 0.0)

	var problems := broken.unique.validate()
	assert_eq(problems.size(), 1)
	assert_string_starts_with(problems[0], "drop_chance")


func test_the_content_check_wants_a_lasting_pity_rule_per_unique() -> void:
	var real_rules := content.dungeon.pity_rules
	var fleeting := PityRuleDef.new()
	fleeting.key = BEARER
	fleeting.persistent = false
	content.dungeon.pity_rules = PityRulesConfig.new()
	content.dungeon.pity_rules.rules = [fleeting] as Array[PityRuleDef]

	var problems := GearContentCheck.find_problems(content)
	content.dungeon.pity_rules = real_rules

	assert_true(problems.has('Unikat "%s": Die Regel des Pech-Ausgleichs muss bleiben.' % BEARER))
	assert_true(problems.has('Unikat "%s": Ohne Regel des Pech-Ausgleichs.' % GLOVES))
	assert_eq(GearContentCheck.find_problems(content), [] as Array[String])


func _ids(uniques: Array[GridEquipmentItemDef]) -> Array[String]:
	var ids: Array[String] = []
	for equipment in uniques:
		ids.append(equipment.id)
	return ids
