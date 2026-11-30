extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 9.3, Etappe 9): Die Referenzfiguren tragen einen Stab mit Runen,
# und die Budget-Figur (Endgear) trägt die stärkste Belegung des Passivbaums, die die Suche findet
# (`PassiveBuildSearch`), und den Stab mit der höchsten gemessenen Stärke.

var _content: GameContent
var _tree: PassiveTree


func before_all() -> void:
	_content = SaveFixture.load_content()
	_tree = PassiveTree.build(_content.passive_tree)


func _figure(figure_name: String) -> ReferenceCharacterDef:
	for figure in _content.balancing.reference_characters:
		if figure.display_name == figure_name:
			return figure
	return null


func _measure(figure: ReferenceCharacterDef, node_ids: PackedStringArray) -> float:
	return ReferenceCharacterCalc.measure_with_nodes(figure, _content, _tree, node_ids)


func test_every_figure_carries_a_staff_and_keeps_its_points() -> void:
	# PRD 9.3: Stab und Runen, die ein Spieler an dieser Stelle realistisch hat; Punktzahl wie
	# vorher (0 / 14 / 28 / 35 / 35 / 50).
	var expected: Dictionary[String, Array] = {
		"Kein Gear": ["novice_staff", 0, 0],
		"Normales Gear": ["copper_staff", 1, 14],
		"Viel gegrindet": ["copper_staff", 1, 28],
		"Mittleres Gear": ["warlock_staff", 2, 35],
		"Deathknight-Gear": ["deathknight_staff", 3, 35],
		"Endgear": ["iron_staff_volley", 3, 50],
	}
	for figure_name in expected:
		var figure := _figure(figure_name)
		assert_not_null(figure, figure_name)
		if figure == null:
			continue
		assert_eq(figure.staff_item_id, expected[figure_name][0], figure_name)
		assert_eq(figure.support_runes.size(), expected[figure_name][1], figure_name)
		assert_eq(figure.passive_nodes.size(), expected[figure_name][2], figure_name)
		var loadout := ReferenceCharacterCalc.get_staff_loadout(figure, _content)
		assert_eq(loadout.get_active_runes().size(), figure.support_runes.size(), "jede Rune wirkt")
		# Keine Figur trägt Mehrfachprojektile oder Feuerring: Jedes Geschoss, das vorbeifliegt,
		# heilt den Warlock und die Bosse höherer Stufen (PRD 5.6, gewollt). Wer diese Bosse
		# angeht, steckt sie nicht ein; mit ihnen gewinnt die Simulation dort keinen Kampf.
		for rune_def in figure.support_runes:
			assert_false(
				rune_def.rune_id in [&"multi_projectile", &"fire_ring"],
				"%s: %s" % [figure_name, rune_def.rune_id]
			)


func test_the_budget_figure_carries_the_strongest_build_the_search_finds() -> void:
	# Gierig von keinem Schlüsselknoten und von den Schlüsselknoten der Liste aus: Die eingecheckte
	# Liste ist mindestens so stark. (Die volle Suche über alle Paare läuft in
	# `tools/find_passive_build.gd`; daraus stammt die Liste.)
	var figure := _figure(_content.balancing.budget_reference_name)
	var evaluate := func(node_ids: PackedStringArray) -> float: return _measure(figure, node_ids)
	var step_cost := _content.balancing.build_search_max_step_cost
	var own_score := _measure(figure, figure.passive_nodes)

	var from_nothing := PassiveBuildSearch.grow(
		_tree, PackedStringArray(), figure.passive_nodes.size(), evaluate, step_cost
	)
	var own_keystones := PackedStringArray()
	for node_id in figure.passive_nodes:
		if node_id.begins_with("keystone:"):
			own_keystones.append_array(_tree.path_to(own_keystones, node_id))
	var from_keystones := PassiveBuildSearch.grow(
		_tree, own_keystones, figure.passive_nodes.size(), evaluate, step_cost
	)

	assert_gte(own_score, _measure(figure, from_nothing) - 0.0001)
	assert_gte(own_score, _measure(figure, from_keystones) - 0.0001)
	assert_eq(PassiveAllocation.keep_connected(_tree, figure.passive_nodes).size(), 50)


func test_the_budget_figure_carries_the_strongest_staff() -> void:
	# Jeder Stab mit drei Runen der Stufe 3 (die drei mit den höchsten gemessenen Faktoren), in der
	# Qualität, in der er drei Plätze hat: Keiner macht die Figur stärker als ihr eigener.
	var figure := _figure(_content.balancing.budget_reference_name)
	var own_power := ReferenceCharacterCalc.compute_power(figure, _content).power
	var own_staff := figure.staff_item_id
	var own_quality := figure.staff_quality
	var strongest := own_power
	for item in _content.items:
		var staff := item as StaffItemDef
		if staff == null:
			continue
		for quality: int in [ItemQuality.Tier.NORMAL, ItemQuality.Tier.MASTERWORK]:
			var slots := StaffRules.support_slot_count_for(
				staff, quality as ItemQuality.Tier, _content.staff_config
			)
			if slots != figure.support_runes.size():
				continue
			figure.staff_item_id = staff.id
			figure.staff_quality = quality
			strongest = maxf(
				strongest, ReferenceCharacterCalc.compute_power(figure, _content).power
			)
	figure.staff_item_id = own_staff
	figure.staff_quality = own_quality

	assert_almost_eq(own_power, strongest, 0.0001)


func test_no_three_runes_in_any_staff_break_the_budget_of_staff_and_runes() -> void:
	# Die Figur trägt den Aufbau, der in der Simulation am stärksten ist (Runen, deren Preise sich
	# nicht stapeln). Nach den Einzel-Faktoren wären die drei Runen mit den höchsten Faktoren noch
	# stärker; auch damit bleibt jeder Stab mit drei Plätzen im Budget.
	var figure := _figure(_content.balancing.budget_reference_name)
	var own_staff := figure.staff_item_id
	var own_quality := figure.staff_quality
	var own_runes := figure.support_runes
	var by_factor: Array[SupportRuneDef] = _content.runes.support_runes.duplicate()
	by_factor.sort_custom(
		func(first: SupportRuneDef, second: SupportRuneDef) -> bool:
			return first.get_power_dps_factor(3) > second.get_power_dps_factor(3)
	)
	figure.support_runes = [] as Array[ReferenceRuneDef]
	for rune: SupportRuneDef in by_factor.slice(0, 3):
		var rune_def := ReferenceRuneDef.new()
		rune_def.rune_id = rune.id
		rune_def.level = 3
		figure.support_runes.append(rune_def)
	var highest_share := 0.0
	for item in _content.items:
		var staff := item as StaffItemDef
		if staff == null:
			continue
		for quality: int in [ItemQuality.Tier.NORMAL, ItemQuality.Tier.MASTERWORK]:
			var slots := StaffRules.support_slot_count_for(
				staff, quality as ItemQuality.Tier, _content.staff_config
			)
			if slots != 3:
				continue
			figure.staff_item_id = staff.id
			figure.staff_quality = quality
			highest_share = maxf(
				highest_share,
				ReferenceCharacterCalc.compute_breakdown(figure, _content).get_share(
					PowerBreakdown.Source.STAFF_RUNES
				)
			)
	figure.staff_item_id = own_staff
	figure.staff_quality = own_quality
	figure.support_runes = own_runes

	assert_gt(highest_share, 0.12)
	assert_lte(highest_share, _content.balancing.staff_runes_max_share)


func test_staff_and_runes_give_the_budget_figure_between_twelve_and_fifteen_percent() -> void:
	# Akzeptanzkriterium 10 des PRDs.
	var figure := _figure(_content.balancing.budget_reference_name)

	var share := ReferenceCharacterCalc.compute_breakdown(figure, _content).get_share(
		PowerBreakdown.Source.STAFF_RUNES
	)

	assert_between(share, 0.12, 0.15)
