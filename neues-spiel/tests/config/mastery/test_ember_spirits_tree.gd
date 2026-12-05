extends GutTest

# Neu (PRD Talentbäume der Zauber 7.3, Etappe 11): der Baum der Glutgeister in der Config mit den
# Startwerten des PRD (Wege Meute, Opfer, Wächter). Die Wirkung prüfen
# test_ember_spirits_talents.gd (Ränge 1 bis 3) und test_ember_spirits_forms.gd (Ränge 4 bis 8).

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _tree: AbilityMasteryTreeDef


func before_all() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	_tree = pool.get_tree(AbilityHit.SOURCE_EMBER_SPIRITS)


func _option(rank_index: int, option_index: int) -> MasteryNodeDef:
	return _tree.ranks[rank_index].options[option_index]


func _ids_of(ranks: Array[MasteryRankDef]) -> Array[Array]:
	var ids: Array[Array] = []
	for rank in ranks:
		var rank_ids: Array[StringName] = []
		for option in rank.options:
			rank_ids.append(option.id)
		ids.append(rank_ids)
	return ids


func test_the_pool_has_a_valid_tree_for_the_ember_spirits() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig

	assert_not_null(_tree)
	assert_eq(_tree.validate(), [] as Array[String])
	assert_eq(pool.validate(), [] as Array[String])
	assert_eq(_tree.display_name, "Glutgeister")
	assert_eq(_tree.glyph_layout.validate(), [] as Array[String])
	assert_eq(pool.trees.find(_tree), 5, "nach dem Glutstrahl")


func test_the_ranks_unlock_at_the_thresholds_of_the_prd() -> void:
	var kills: Array[int] = []
	for rank in _tree.ranks:
		kills.append(rank.required_kills)

	assert_eq(kills, [200, 1000, 2000, 3500, 5500, 8000, 11500, 15000] as Array[int])
	assert_eq(
		_ids_of(_tree.ranks),
		[
			[&"spirits_glutkrallen", &"spirits_langlebig"],
			[&"spirits_jagdfieber", &"spirits_brandopfer", &"spirits_schutzgeist"],
			[&"spirits_weiterjagen", &"spirits_trauerglut", &"spirits_geisterwacht"],
			[&"spirits_schwarm", &"spirits_koloss", &"spirits_irrlichter"],
			[&"spirits_uebermacht", &"spirits_stampfen", &"spirits_zwielicht"],
			[&"spirits_sammelgeister", &"spirits_feuertaufe", &"spirits_glutfaehrte"],
			[&"spirits_meisterkarte"],
			[&"spirits_geistersprung", &"spirits_letztes_geleit"],
		]
	)


## Rang 3 und 5 verlangen ihren Weg davor, die Ränge 4, 6, 7 und 8 den ganzen Rang davor.
func test_each_rank_needs_the_rank_before() -> void:
	var third: Array[StringName] = [
		&"spirits_weiterjagen", &"spirits_trauerglut", &"spirits_geisterwacht"
	]
	var deep: Array[StringName] = [&"spirits_uebermacht", &"spirits_stampfen", &"spirits_zwielicht"]
	var sixth: Array[StringName] = [
		&"spirits_sammelgeister", &"spirits_feuertaufe", &"spirits_glutfaehrte"
	]
	assert_eq(_option(2, 0).required_node_ids, [&"spirits_jagdfieber"] as Array[StringName])
	assert_eq(_option(2, 1).required_node_ids, [&"spirits_brandopfer"] as Array[StringName])
	assert_eq(_option(2, 2).required_node_ids, [&"spirits_schutzgeist"] as Array[StringName])
	for option in _tree.ranks[3].options:
		assert_eq(option.required_node_ids, third, option.id)
	assert_eq(_option(4, 0).required_node_ids, [&"spirits_schwarm"] as Array[StringName])
	assert_eq(_option(4, 1).required_node_ids, [&"spirits_koloss"] as Array[StringName])
	assert_eq(_option(4, 2).required_node_ids, [&"spirits_irrlichter"] as Array[StringName])
	for option in _tree.ranks[5].options:
		assert_eq(option.required_node_ids, deep, option.id)
	assert_eq(_option(6, 0).required_node_ids, sixth)
	for option in _tree.ranks[7].options:
		assert_eq(option.required_node_ids, [&"spirits_meisterkarte"] as Array[StringName])
	assert_true(_option(6, 0).effects.is_empty(), "die Meisterkarte selbst wirkt nicht")


## Formen der Knoten wie in der Tabelle des PRD (rund / eckig).
func test_the_talents_have_the_shapes_of_the_prd() -> void:
	var round := MasteryNodeDef.Shape.ROUND
	var square := MasteryNodeDef.Shape.SQUARE
	var expected: Array[Array] = [
		[round, round],
		[square, square, square],
		[square, square, round],
		[square, square, square],
		[round, round, round],
		[round, square, square],
		[square],
		[square, square],
	]
	for rank_index in expected.size():
		for option_index in _tree.ranks[rank_index].options.size():
			var option := _option(rank_index, option_index)
			assert_eq(option.shape, expected[rank_index][option_index], option.id)


func test_the_first_talents_carry_the_start_values_of_the_prd() -> void:
	assert_eq((_option(0, 0).effects[0] as DamageBonusEffect).percent, 10.0)
	var long_lived := _option(0, 1).effects[0] as SpiritLifetimeEffect
	assert_almost_eq(long_lived.lifetime_percent, 100.0 / 3.0, 0.0001)
	assert_eq((_option(1, 0).effects[0] as HuntingFeverEffect).speedup_percent, 25.0)
	var offering := _option(1, 1).effects[0] as BurntOfferingEffect
	assert_eq([offering.cost_ms, offering.damage_percent], [1000.0, 40.0])
	var guardian := _option(1, 2).effects[0] as GuardianSpiritEffect
	assert_eq([guardian.radius_px, guardian.push_px], [100.0, 50.0])
	var hunt_on := _option(2, 0).effects[0] as HuntOnEffect
	assert_eq([hunt_on.radius_px, hunt_on.damage_percent], [120.0, 50.0])
	var mourning := _option(2, 1).effects[0] as MourningEmberEffect
	assert_eq([mourning.damage_percent, mourning.duration_ms], [15.0, 5000.0])
	assert_eq(mourning.max_stacks, 3)
	var ward := _option(2, 2).effects[0] as SpiritWardEffect
	assert_eq([ward.percent_per_spirit, ward.max_percent], [3.0, 15.0])


func test_the_later_talents_carry_the_start_values_of_the_prd() -> void:
	var swarm := _option(3, 0).effects[0] as SpiritSwarmEffect
	assert_eq([swarm.damage_percent, swarm.lifetime_ms], [60.0, 6000.0])
	assert_eq([swarm.per_spirit, swarm.max_total], [1, 12])
	assert_eq((_option(3, 1).effects[0] as ColossusEffect).radius_px, 50.0)
	var wisps := _option(3, 2).effects[0] as WispsEffect
	assert_eq([wisps.orb_speed_px, wisps.range_percent], [500.0, 25.0])
	var overpower := _option(4, 0).effects[0] as OverpowerEffect
	assert_eq([overpower.percent_per_hit, overpower.max_percent], [15.0, 60.0])
	var stomp := _option(4, 1).effects[0] as StompEffect
	assert_eq([stomp.radius_px, stomp.push_px], [80.0, 40.0])
	assert_eq((_option(4, 2).effects[0] as TwilightEffect).damage_percent, 60.0)
	assert_eq((_option(5, 0).effects[0] as CollectorSpiritsEffect).radius_px, 80.0)
	assert_eq((_option(5, 1).effects[0] as BaptismOfFireEffect).damage_percent, 200.0)
	var trail := _option(5, 2).effects[0] as EmberTrailEffect
	assert_eq([trail.width_px, trail.damage_percent], [30.0, 30.0])
	assert_eq(trail.max_targets, 4)
	assert_true(_option(7, 0).effects[0] is SpiritLeapEffect)
	var escort := _option(7, 1).effects[0] as LastEscortEffect
	assert_eq([escort.life_percent, escort.heal_percent, escort.max_heal_percent], [35.0, 0.5, 3.0])


## Neue Inhalte zählen vorerst nicht zur Spielerstärke (Budget, Daniel 03.12.2026).
func test_no_talent_counts_for_the_player_power() -> void:
	for rank in _tree.ranks:
		for option in rank.options:
			assert_eq(option.power_dps_factor, 1.0, option.id)
			assert_eq(option.power_ehp_factor, 1.0, option.id)


func test_every_talent_describes_its_strength() -> void:
	var texts := (load(UI_CONFIG_PATH) as DungeonUiConfig).strength_texts
	assert_eq(texts.validate(), [] as Array[String])

	for rank in _tree.ranks:
		for option in rank.options:
			assert_false(option.description.is_empty(), option.id)
			for effect in option.effects:
				assert_false(effect.describe_strength(texts).is_empty(), option.id)
	assert_eq(
		_option(1, 1).effects[0].describe_strength(texts),
		"Jeder Stoß: −1 s Leben des Geists, +40 % Schaden"
	)


## Die Glyphe trägt die Farben der Glutgeister (Geisterorange gewählt, Nebelviolett wählbar;
## Regel 14), hat einen Platz je Option und keine leeren Plätze.
func test_the_glyph_has_the_colors_of_the_ember_spirits_and_a_place_for_every_option() -> void:
	var layout := _tree.glyph_layout
	assert_eq(layout.chosen_color, Color(1.0, 0.6, 0.3))
	assert_eq(layout.available_color, Color(0.72, 0.58, 0.95))
	assert_eq(layout.positions.size(), _tree.ranks.size())
	for rank_index in _tree.ranks.size():
		assert_eq(layout.positions[rank_index].size(), _tree.ranks[rank_index].options.size())
	assert_true(layout.placeholder_positions.is_empty())


## Kein Glutgeister-Talent braucht ein Element (Wechsel-Runen nehmen ihm nichts).
func test_no_talent_needs_an_element() -> void:
	for rank in _tree.ranks:
		for option in rank.options:
			assert_eq(option.get_required_element(), Element.Kind.NONE, option.id)
