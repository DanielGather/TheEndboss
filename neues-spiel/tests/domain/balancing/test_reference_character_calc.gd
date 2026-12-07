extends GutTest

# Neu (PRD Balancing-Leiter 10): Aus einer Referenzfigur werden Endwerte, Spielerstärke und die
# Aufteilung nach Quelle gerechnet, mit denselben Rechnungen wie für die echte Figur. Echter Inhalt:
# Jedes Teil der Testfigur würfelt den Grundwert Leben T1 (36 x 1,5 = 54 Leben) und den Affix
# Angriffsschaden T1 (0,12), beide mit Wurf 0 (gear_affix_config.tres); Lebensknoten des
# Passivbaums +0,33 (seit der Härtung vom 18.11.2026), Glutkraft +10 % Schaden.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _figure(
	item_ids: Array[String] = [],
	passive_nodes: PackedStringArray = PackedStringArray(),
	talent_ids: Array[StringName] = []
) -> ReferenceCharacterDef:
	var figure := ReferenceCharacterDef.new()
	figure.display_name = "Test"
	for item_id in item_ids:
		var gear := ReferenceGearDef.new()
		gear.item_id = item_id
		gear.base_affix_id = &"life"
		gear.base_tier = 1
		gear.affix_ids = [&"attack_damage"] as Array[StringName]
		gear.affix_tiers = [1] as Array[int]
		gear.roll_t = 0.0
		figure.gear.append(gear)
	figure.passive_nodes = passive_nodes
	figure.talent_node_ids = talent_ids
	return figure


func _base_stats() -> FinalStats:
	return CharacterStats.compute_final_stats([], _content)


func test_a_figure_without_anything_has_the_base_values_and_the_normalized_power() -> void:
	var figure := _figure()

	assert_eq(ReferenceCharacterCalc.compute_stats(figure, _content).max_hp.total, 100.0)
	assert_eq(
		ReferenceCharacterCalc.compute_power(figure, _content).power,
		_content.dungeon.power.normalized_value
	)


func test_gear_counts_like_equipment_with_its_rolled_values_and_quality() -> void:
	var figure := _figure(["warlock_chestplate"] as Array[String])
	var plain := ReferenceCharacterCalc.compute_stats(figure, _content)
	assert_almost_eq(plain.max_hp.total, 154.0, 0.0001)
	assert_almost_eq(plain.attack_damage.flat_bonus, 0.12, 0.0001)

	figure.gear[0].quality = ItemQuality.Tier.MASTERWORK
	var better := ReferenceCharacterCalc.compute_stats(figure, _content)

	# Meisterwerk: +20 % auf alle Werte, 54 x 1,2 = 64,8.
	assert_almost_eq(better.max_hp.total, 164.8, 0.0001)
	assert_almost_eq(better.attack_damage.flat_bonus, 0.144, 0.0001)


func test_passive_nodes_add_their_bonus_and_can_be_left_out() -> void:
	var nodes := PackedStringArray(["way:start:leben:0", "way:start:leben:1"])
	var figure := _figure(["warlock_chestplate"] as Array[String], nodes)

	assert_almost_eq(
		# Zwei Wegknoten der Beständigkeit, je +0,25 Leben.
		ReferenceCharacterCalc.compute_stats(figure, _content).max_hp.total,
		154.5,
		0.0001
	)
	assert_almost_eq(
		ReferenceCharacterCalc.compute_stats(figure, _content, true, false).max_hp.total,
		154.0,
		0.0001
	)
	assert_eq(
		ReferenceCharacterCalc.compute_stats(figure, _content, false, false).max_hp.total, 100.0
	)


func test_the_talents_go_into_the_power() -> void:
	var talent_ids: Array[StringName] = [&"fireball_glutkraft", &"gibt_es_nicht"]
	var figure := _figure([] as Array[String], PackedStringArray(), talent_ids)

	var nodes := ReferenceCharacterCalc.get_talent_nodes(figure, _content)

	assert_eq(nodes.size(), 1, "unbekannte IDs fehlen")
	assert_almost_eq(
		ReferenceCharacterCalc.compute_power(figure, _content).dps,
		ReferenceCharacterCalc.compute_power(_figure(), _content).dps * 1.1,
		0.0001
	)


func test_the_breakdown_splits_the_figure_by_source() -> void:
	var nodes := PackedStringArray(["way:start:leben:0"])
	var talent_ids: Array[StringName] = [&"fireball_glutkraft"]
	var figure := _figure(["warlock_chestplate"] as Array[String], nodes, talent_ids)

	var breakdown := ReferenceCharacterCalc.compute_breakdown(figure, _content)

	var total := 0.0
	for source: PowerBreakdown.Source in PowerBreakdown.Source.values():
		# Die Figur trägt keinen Stab: „Stab und Runen“ hat keinen Anteil.
		if source != PowerBreakdown.Source.STAFF_RUNES:
			assert_gt(breakdown.get_share(source), 0.0)
		total += breakdown.get_share(source)
	assert_almost_eq(total, 1.0, 0.0001)


func test_the_real_reference_figures_get_stronger_in_their_order() -> void:
	var previous_power := 0.0
	for figure in _content.balancing.reference_characters:
		var power := ReferenceCharacterCalc.compute_power(figure, _content).power

		assert_gt(power, previous_power, figure.display_name)
		previous_power = power


func test_the_features_of_a_keystone_count_in_the_power() -> void:
	# Härtung (18.11.2026): Seelenfeuer macht 15 % mehr Schaden; die Power rechnet den Effekt wie
	# bei einem Talent. Der Schlüsselknoten liegt hinter dem Cluster "opfer".
	var tree := PassiveTree.build(_content.passive_tree)
	var with_keystone := tree.path_to(PackedStringArray(), "keystone:seelenfeuer")
	var to_notable := with_keystone.slice(0, with_keystone.size() - 1)

	var without := ReferenceCharacterCalc.compute_power(_figure([], to_notable), _content)
	var with := ReferenceCharacterCalc.compute_power(_figure([], with_keystone), _content)

	# Seit PRD Schadensrechnung wie in PoE (07.12.) liegen die 15 % im selben Topf wie die Prozente
	# auf den Angriffsschaden aus den Knoten des Wegs: (1 + p + 0,15) / (1 + p).
	var figure_stats := ReferenceCharacterCalc.compute_stats(_figure([], with_keystone), _content)
	var increased := figure_stats.get_attack_increased()
	assert_almost_eq(with.dps, without.dps * (1.0 + increased + 0.15) / (1.0 + increased), 0.0001)
	assert_eq(
		ReferenceCharacterCalc.get_passive_nodes(_figure([], with_keystone), _content).size(),
		with_keystone.size()
	)


# Neu (PRD_Rahmen_Umrandung 6, Daniel 23.11.2026): Eine Referenzfigur kann Rahmen mit Typ und Lage
# haben. Von Hand: Deathknight-Helm (2 x 2, gewürfelt +54 Leben) bei 0, 0 in einem Achteck-Rahmen
# (Fläche 2 x 2 bei 1, 1 der Form, also Rahmen bei -1, -1) vom Typ Leben: +25 % und volle Fläche
# +10 %, zusammen 54 x 0,35 = 18,9 Leben mehr.
func test_a_frame_of_the_figure_strengthens_the_item_in_its_area() -> void:
	var figure := _figure(["deathknight_helm"] as Array[String])
	var without_frame := ReferenceCharacterCalc.compute_stats(figure, _content).max_hp.total
	var frame := ReferenceFrameDef.new()
	frame.item_id = "copper_octagon_frame"
	frame.type_id = "leben"
	frame.column = -1
	frame.row = -1
	figure.frames.append(frame)

	var with_frame := ReferenceCharacterCalc.compute_stats(figure, _content).max_hp.total

	assert_almost_eq(with_frame - without_frame, 18.9, 0.001)


func test_frames_count_as_gear_in_the_breakdown() -> void:
	var figure := _figure(["deathknight_helm"] as Array[String])
	var frame := ReferenceFrameDef.new()
	frame.item_id = "copper_octagon_frame"
	frame.type_id = "leben"
	frame.column = -1
	frame.row = -1
	figure.frames.append(frame)

	var without_gear := ReferenceCharacterCalc.compute_stats(figure, _content, false)

	assert_eq(without_gear.max_hp.total, _base_stats().max_hp.total)
