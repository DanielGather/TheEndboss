extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 7): Was die Optik vom Kettenblitz mit den Formen
# bekommt. Wanderfunke und Kettenreaktion zeichnen ihre Sprünge erst, wenn sie landen, vom vorigen
# Einschlag zum Gegner, wo er dann steht (`get_late_strikes`, je Bild neu); die Gewitterwand
# bekommt eine Linie mit Anfang, Ende und Breite (`SpellImpact.wall_width_px`). Am Schaden ändert
# sich nichts.

const CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"

var _config: ChainLightningConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as ChainLightningConfig


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		talents
	)


func _row(count: int, gap: float) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(100.0 + index * gap, 0.0)))
	return enemies


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


func _spell_at(position: Vector2) -> ChainLightningStartSpell:
	var spell := ChainLightningStartSpell.create(_config, 0)
	spell.note_figure_position(position)
	spell.note_figure_position(position)
	return spell


func _links_of(impacts: Array[SpellImpact]) -> Array[SpellImpact]:
	return impacts.filter(
		func(impact: SpellImpact) -> bool:
			return impact.blast_radius_px <= 0.0 and impact.wall_width_px <= 0.0
	)


func test_without_a_form_the_whole_chain_is_drawn_at_once() -> void:
	var spell := _spell_at(Vector2.ZERO)
	spell.strike(
		_stats([] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "e0", _row(6, 50.0), _rng()
	)

	assert_eq(_links_of(spell.get_last_strike_impacts()).size(), 1 + _config.jump_count)
	assert_true(spell.advance_ground(16.0, _row(6, 50.0)).is_empty())
	assert_true(spell.get_late_strikes().is_empty())


func test_the_wandering_spark_draws_each_jump_where_its_target_stands_when_it_lands() -> void:
	var spark := WanderingSparkEffect.new()
	var stats := _stats([spark] as Array[AbilityUpgradeEffect])
	var spell := _spell_at(Vector2.ZERO)
	var enemies := _row(30, 50.0)
	spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())

	assert_eq(
		_links_of(spell.get_last_strike_impacts()).size(), 1, "nur der erste Einschlag sofort"
	)
	enemies[1].position += Vector2(0.0, 40.0)
	spell.advance_ground(spark.step_ms, enemies)
	var late := spell.get_late_strikes()

	assert_eq(late.size(), 1)
	assert_eq(late[0].origin, enemies[0].position, "vom ersten Einschlag")
	assert_eq(late[0].impacts.size(), 1)
	assert_eq(late[0].impacts[0].position, enemies[1].position, "wo der Gegner jetzt steht")
	spell.advance_ground(1.0, enemies)
	assert_true(spell.get_late_strikes().is_empty(), "je Bild neu")
	spell.advance_ground(spark.step_ms, enemies)
	assert_eq(spell.get_late_strikes()[0].origin, enemies[1].position, "vom vorigen Sprung weiter")


func test_a_wandering_jump_onto_a_dead_target_is_not_drawn() -> void:
	var spark := WanderingSparkEffect.new()
	var spell := _spell_at(Vector2.ZERO)
	var enemies := _row(30, 50.0)
	spell.strike(
		_stats([spark] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "e0", enemies, _rng()
	)
	var without_second: Array[TargetCandidate] = []
	without_second.assign(
		enemies.filter(func(enemy: TargetCandidate) -> bool: return enemy.id != "e1")
	)

	spell.advance_ground(spark.step_ms, without_second)

	assert_true(spell.get_late_strikes().is_empty())


func test_the_chain_reaction_is_drawn_from_the_end_of_the_chain() -> void:
	var reaction := ChainReactionEffect.new()
	var spell := _spell_at(Vector2.ZERO)
	var enemies := _row(4 + reaction.max_extra_jumps + 2, 50.0)
	spell.strike(
		_stats([reaction] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "e0", enemies, _rng()
	)
	var alive: Array[TargetCandidate] = []
	alive.assign(enemies.filter(func(enemy: TargetCandidate) -> bool: return enemy.id != "e1"))

	spell.advance_ground(16.0, alive)
	var late := spell.get_late_strikes()

	assert_eq(late.size(), 1)
	assert_eq(late[0].origin, enemies[_config.jump_count].position, "Ende der Hauptkette")
	assert_eq(late[0].impacts.size(), 1)
	assert_eq(late[0].impacts[0].position, enemies[_config.jump_count + 1].position)


func test_the_thunder_wall_gets_a_line_from_the_figure_through_the_target() -> void:
	var wall := ThunderWallEffect.new()
	var stats := _stats([wall] as Array[AbilityUpgradeEffect])
	var figure := Vector2(-50.0, 0.0)
	var spell := _spell_at(figure)
	spell.strike(stats, figure, "e0", _row(4, 80.0), _rng())

	var marks := spell.get_last_strike_impacts().filter(
		func(impact: SpellImpact) -> bool: return impact.wall_width_px > 0.0
	)

	assert_eq(marks.size(), 1)
	var mark: SpellImpact = marks[0]
	assert_eq(mark.wall_from, figure)
	assert_almost_eq(mark.position.distance_to(figure), stats.range_px, 0.001)
	assert_almost_eq(mark.position.y, 0.0, 0.001)
	assert_eq(mark.wall_width_px, wall.width_px)


func test_the_storm_wall_line_reaches_behind_the_figure() -> void:
	var stats := _stats(
		[ThunderWallEffect.new(), StormWallEffect.new()] as Array[AbilityUpgradeEffect]
	)
	var spell := _spell_at(Vector2.ZERO)
	spell.strike(stats, Vector2.ZERO, "e0", _row(4, 80.0), _rng())

	var marks := spell.get_last_strike_impacts().filter(
		func(impact: SpellImpact) -> bool: return impact.wall_width_px > 0.0
	)

	assert_almost_eq((marks[0] as SpellImpact).wall_from.x, -stats.range_px, 0.001)
