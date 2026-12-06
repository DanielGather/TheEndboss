extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 9.2 und 9.4 Schritt 2, Etappe 3): Das Budget prüft vier Quellen.
# „Stab und Runen“ darf höchstens 15 % der Stärke der Budget-Figur geben (Entscheidung von Daniel
# vom 29.11.2026). Eine Referenzfigur trägt dafür einen Stab mit Runen.

var _content: GameContent


func before_each() -> void:
	_content = load(SaveFixture.GAME_CONTENT_PATH).duplicate() as GameContent


func _rune(rune_id: StringName, level: int) -> ReferenceRuneDef:
	var rune := ReferenceRuneDef.new()
	rune.rune_id = rune_id
	rune.level = level
	return rune


## Eine Figur mit dem Knochenzepter (als Meisterwerk drei Plätze) und drei Runen der Stufe 3 als
## Budget-Figur.
func _use_staff_figure() -> ReferenceCharacterDef:
	var figure := ReferenceCharacterDef.new()
	figure.display_name = "Endgear"
	figure.staff_item_id = "deathknight_staff"
	figure.staff_quality = ItemQuality.Tier.MASTERWORK
	figure.support_runes = (
		[_rune(&"pierce", 3), _rune(&"burst", 3), _rune(&"heavy_ember", 3)]
		as Array[ReferenceRuneDef]
	)
	var ladder := BalancingLadderConfig.new()
	ladder.reference_characters = [figure] as Array[ReferenceCharacterDef]
	_content.balancing = ladder
	return figure


func test_the_real_ladder_allows_fifteen_percent_and_is_within_its_budget() -> void:
	assert_almost_eq(_content.balancing.staff_runes_max_share, 0.15, 0.0001)
	assert_almost_eq(
		_content.balancing.get_max_share(PowerBreakdown.Source.STAFF_RUNES), 0.15, 0.0001
	)
	assert_eq(PowerBudget.check(_content), [] as Array[String])
	assert_eq(_content.validate(), [] as Array[String])


func test_a_figure_carries_its_staff_and_runes_as_a_loadout() -> void:
	var figure := _use_staff_figure()
	var staff := _content.get_item("deathknight_staff") as StaffItemDef

	var loadout := ReferenceCharacterCalc.get_staff_loadout(figure, _content)

	# Drei wirkende Runen der Stufe 3 (ihre gemessenen Faktoren) mal die Eigenschaft des Stabs.
	assert_eq(loadout.get_active_runes().size(), 3)
	var expected := staff.staff_trait.power_dps_factor
	for rune_id: StringName in [&"pierce", &"burst", &"heavy_ember"]:
		expected *= _content.runes.get_support_rune(rune_id).get_power_dps_factor(3)
	assert_almost_eq(loadout.power_dps_factor, expected, 0.000001)
	assert_eq(_content.validate(), [] as Array[String])


func test_a_figure_without_a_staff_has_no_loadout() -> void:
	var figure := ReferenceCharacterDef.new()
	figure.display_name = "Ohne Stab"

	assert_null(ReferenceCharacterCalc.get_staff_loadout(figure, _content))


func test_staff_and_runes_above_their_share_are_reported() -> void:
	_use_staff_figure()
	_content.balancing.staff_runes_max_share = 0.01
	var share := PowerBudget.compute_budget_breakdown(_content).get_share(
		PowerBreakdown.Source.STAFF_RUNES
	)

	# Der Blutpakt des Knochenzepters kostet 45 % Leben; unterm Strich bleibt spürbar Stärke.
	assert_gt(share, 0.1, "drei Runen der Stufe 3 geben spürbar Stärke")
	assert_eq(
		PowerBudget.check(_content),
		(
			["Stab und Runen geben %d %% der Stärke, Budget 1 %%." % roundi(share * 100.0)]
			as Array[String]
		)
	)


func test_the_ladder_row_and_the_fighter_know_the_loadout() -> void:
	var figure := _use_staff_figure()

	var row := LadderRow.build_all(_content)[0]
	var fighter := SimulatedFighter.from_figure(figure, _content)

	assert_gt(row.breakdown.get_share(PowerBreakdown.Source.STAFF_RUNES), 0.0)
	assert_gt(row.power, 100.0)
	var tally := AbilityEffectTally.from_effects(fighter.get_boss_effects())
	assert_eq(tally.pierce_hit_limit, 3, "Durchbohren Stufe 3")
	assert_almost_eq(tally.explosion_radius_px, 90.0, 0.0001, "Glutbersten Stufe 3")
	assert_eq(
		AbilityEffectTally.from_effects(fighter.get_fireball_mastery_effects()).pierce_hit_limit, 3
	)


func test_an_unknown_staff_or_rune_of_a_figure_is_reported() -> void:
	var figure := _use_staff_figure()
	figure.staff_item_id = "gear_head"
	figure.support_runes = (
		[_rune(&"no_such_rune", 1), _rune(&"pierce", 9)] as Array[ReferenceRuneDef]
	)

	var problems := "\n".join(_content.validate())

	assert_string_contains(problems, '"gear_head" ist kein Stab')
	assert_string_contains(problems, '"no_such_rune"')
	assert_string_contains(problems, "Stufe 9")
