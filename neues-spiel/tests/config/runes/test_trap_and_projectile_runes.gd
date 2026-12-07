extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4): Kettenzündung (Falle), Sog und Zeitzünder
# (Projektil) im Runen-Katalog. Erwartete Werte aus der Tabelle in 4.6 (Stufe 1 / 2 / 3), die
# wirkenden Stufen 4 bis 6 im selben Schritt weiter. Sie zählen nicht zur Spielerstärke (Faktor 1).

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = load(CATALOG_PATH) as RuneCatalog


func _tally(rune_id: StringName, level: int) -> AbilityEffectTally:
	var effects: Array[AbilityUpgradeEffect] = [
		_catalog.get_support_rune(rune_id).get_effect(level)
	]
	return AbilityEffectTally.from_effects(effects)


func test_the_chain_fuse_needs_a_trap_and_grows_its_reach_and_bonus() -> void:
	var rune := _catalog.get_support_rune(&"chain_fuse")
	assert_eq(rune.required_tags, AbilityTag.Tag.TRAP)
	var radii: Array[float] = []
	var bonuses: Array[float] = []
	for level in range(1, 7):
		var trap := _tally(&"chain_fuse", level).trap_shape
		radii.append(trap.chain_radius_px)
		bonuses.append(trap.chain_bonus_percent)
	assert_eq(radii, [150.0, 200.0, 250.0, 300.0, 350.0, 400.0] as Array[float])
	assert_eq(bonuses, [10.0, 15.0, 20.0, 25.0, 30.0, 35.0] as Array[float])


func test_the_pull_needs_a_projectile_and_costs_speed() -> void:
	var rune := _catalog.get_support_rune(&"pull")
	assert_eq(rune.required_tags, AbilityTag.Tag.PROJECTILE)
	var radii: Array[float] = []
	for level in range(1, 7):
		var tally := _tally(&"pull", level)
		radii.append(tally.projectile_course.pull_radius_px)
		assert_gt(tally.projectile_course.pull_speed_px_per_s, 0.0)
		assert_almost_eq(tally.projectile_speed_multiplier, 0.85, 0.0001, "−15 % Geschosstempo")
	assert_eq(radii, [60.0, 80.0, 100.0, 120.0, 140.0, 160.0] as Array[float])


func test_the_delayed_blast_needs_a_projectile_and_blows_up_after_a_second() -> void:
	var rune := _catalog.get_support_rune(&"delayed_blast")
	assert_eq(rune.required_tags, AbilityTag.Tag.PROJECTILE)
	var percents: Array[float] = []
	for level in range(1, 7):
		var course := _tally(&"delayed_blast", level).projectile_course
		percents.append(course.delayed_blast_percent)
		assert_eq(course.delayed_blast_ms, 1000.0)
		assert_eq(course.delayed_blast_radius_px, 70.0)
	assert_eq(percents, [140.0, 170.0, 200.0, 230.0, 260.0, 290.0] as Array[float])


func test_none_of_them_counts_for_the_player_power_or_costs_damage_or_cooldown() -> void:
	for rune_id: StringName in [&"chain_fuse", &"pull", &"delayed_blast"]:
		var rune := _catalog.get_support_rune(rune_id)
		assert_eq(rune.power_dps_factor_by_level, [1.0, 1.0, 1.0, 1.0, 1.0, 1.0] as Array[float])
		assert_eq(rune.damage_cost_percent_by_level, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array[float])
		assert_eq(
			rune.cooldown_cost_percent_by_level, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] as Array[float]
		)


func test_the_chain_fuse_pull_and_delayed_blast_drop() -> void:
	# Seit dem Shop-Umbau (07.12.) fällt die Kettenzündung selten (vorher nur beim Händler).
	assert_almost_eq(_catalog.drops.weights[&"chain_fuse"], 0.3, 0.0001)
	assert_almost_eq(_catalog.drops.weights[&"pull"], 0.6, 0.0001)
	assert_almost_eq(_catalog.drops.weights[&"delayed_blast"], 0.6, 0.0001)


func test_the_rune_mine_rune_casts_the_rune_mine_and_fits_the_area_runes() -> void:
	var skill_rune := _catalog.get_skill_rune(&"rune_mine")
	assert_not_null(skill_rune)
	assert_eq(skill_rune.ability_id, DungeonAbility.Id.RUNE_MINE)
	assert_eq(skill_rune.id, AbilityHit.SOURCE_RUNE_MINE)
	# Seit dem Shop-Umbau (07.12.) sicher beim ersten Abschluss des Friedhofs auf Stufe 8.
	assert_eq(skill_rune.first_clear_dungeon_id, "graveyard")
	assert_eq(skill_rune.first_clear_dungeon_tier, 8)
	var content := load(SaveFixture.GAME_CONTENT_PATH) as GameContent
	var tags := content.dungeon.abilities.rune_mine.traits.tags
	for fitting: StringName in [
		&"chain_fuse", &"lens", &"expansion", &"lingering", &"vortex", &"pulsing"
	]:
		assert_true(_catalog.get_support_rune(fitting).fits_tags(tags), fitting)
	assert_false(_catalog.get_support_rune(&"pull").fits_tags(tags))
	assert_false(
		_catalog.get_support_rune(&"chain_fuse").fits_tags(
			content.dungeon.abilities.pulse.traits.tags
		)
	)
