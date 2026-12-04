extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 6, Etappe 7): die Runen für Kette und Geschosse im Runen-Katalog,
# seit Etappe 8 auch die für Flächen und Auren.
# Erwartete Werte aus der Tabelle in PRD 6 (Gabelblitz: Abklingzeit bewusst +20 / +15 / +25 % statt
# +15 / +20 / +25 %, damit Stufe 2 besser ist als Stufe 1; NOTES).

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const SPELL_RUNE_IDS: Array[StringName] = [
	&"branching",
	&"fork_strike",
	&"surge",
	&"ricochet",
	&"seeking",
	&"lens",
	&"expansion",
	&"lingering",
	&"pulsing",
	&"vortex",
]

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = load(CATALOG_PATH) as RuneCatalog


func _tally(rune_id: StringName, level: int) -> AbilityEffectTally:
	var effects: Array[AbilityUpgradeEffect] = [
		_catalog.get_support_rune(rune_id).get_effect(level)
	]
	return AbilityEffectTally.from_effects(effects)


# PRD Kettenblitz/Pulsschlag 6, Etappe 7: Die Runen für Kette und Geschosse zählen nicht zur
# Spielerstärke (Daniel, 03.12.2026), fallen seit Etappe 9 als Beute (Gewicht 0,6) und haben je eine
# eigene Akzentfarbe (Regel 14).
func test_the_chain_and_projectile_runes_do_not_count_and_drop_a_little_rarer() -> void:
	for rune_id in SPELL_RUNE_IDS:
		var rune := _catalog.get_support_rune(rune_id)
		assert_eq(
			rune.power_dps_factor_by_level.slice(0, 3), [1.0, 1.0, 1.0] as Array[float], rune_id
		)
		assert_almost_eq(_catalog.drops.weights.get(rune_id, 0.0), 0.6, 0.0001, rune_id)
	var colors: Array[Color] = []
	for rune in _catalog.support_runes:
		assert_false(colors.has(rune.accent_color), "Farbe von %s doppelt" % rune.id)
		colors.append(rune.accent_color)


func test_the_chain_runes_add_jumps_forks_and_growth() -> void:
	var jumps: Array[int] = []
	var forks: Array[int] = []
	var growth: Array[float] = []
	for level: int in [1, 2, 3]:
		jumps.append(_tally(&"branching", level).chain_shape.extra_jumps)
		forks.append(_tally(&"fork_strike", level).chain_shape.fork_count)
		growth.append(_tally(&"surge", level).chain_shape.jump_growth_percent)
		assert_eq(_tally(&"surge", level).chain_shape.first_hit_price_percent, 30.0)
	assert_eq(jumps, [1, 2, 3] as Array[int])
	assert_eq(forks, [1, 1, 2] as Array[int])
	assert_eq(growth, [5.0, 10.0, 15.0] as Array[float])
	var branching := _catalog.get_support_rune(&"branching")
	assert_eq(
		branching.damage_cost_percent_by_level.slice(0, 3), [10.0, 15.0, 20.0] as Array[float]
	)
	var fork := _catalog.get_support_rune(&"fork_strike")
	assert_eq(fork.cooldown_cost_percent_by_level.slice(0, 3), [20.0, 15.0, 25.0] as Array[float])


func test_the_projectile_course_runes_bounce_and_seek() -> void:
	var bounces: Array[int] = []
	var turns: Array[float] = []
	var speeds: Array[float] = []
	for level: int in [1, 2, 3]:
		var ricochet := _tally(&"ricochet", level).projectile_course
		bounces.append(ricochet.bounces)
		assert_eq(ricochet.bounce_damage_loss_percent, 10.0)
		var seeking := _tally(&"seeking", level)
		turns.append(seeking.projectile_course.seek_turn_deg_per_s)
		speeds.append(seeking.projectile_speed_multiplier)
	assert_eq(bounces, [1, 2, 3] as Array[int])
	assert_eq(turns, [60.0, 90.0, 120.0] as Array[float])
	var expected_speeds: Array[float] = [0.75, 0.8, 0.85]
	for index in expected_speeds.size():
		assert_almost_eq(speeds[index], expected_speeds[index], 0.0001)


# Etappe 8: die Runen für Flächen und Auren, Werte aus der Tabelle in PRD 6.
func test_the_area_runes_change_damage_radius_cooldown_ground_and_pull() -> void:
	var damage: Array[float] = []
	var areas: Array[float] = []
	var cooldowns: Array[float] = []
	var durations: Array[float] = []
	var pulls: Array[float] = []
	for level: int in [1, 2, 3]:
		damage.append(_tally(&"lens", level).damage_bonus_percent)
		assert_eq(_tally(&"lens", level).area_bonus_percent, -25.0)
		areas.append(_tally(&"expansion", level).area_bonus_percent)
		cooldowns.append(_tally(&"pulsing", level).cooldown_multiplier)
		assert_eq(_tally(&"pulsing", level).area_bonus_percent, -20.0)
		durations.append(_tally(&"lingering", level).area_shape.ground.duration_ms)
		pulls.append(_tally(&"vortex", level).area_shape.pull_px)
	assert_eq(damage, [25.0, 35.0, 45.0] as Array[float])
	assert_eq(areas, [30.0, 45.0, 60.0] as Array[float])
	var expected_cooldowns: Array[float] = [0.75, 0.65, 0.55]
	for index in expected_cooldowns.size():
		assert_almost_eq(cooldowns[index], expected_cooldowns[index], 0.0001)
	assert_eq(durations, [2000.0, 3000.0, 4000.0] as Array[float])
	assert_eq(pulls, [30.0, 45.0, 60.0] as Array[float])
	var expansion := _catalog.get_support_rune(&"expansion")
	assert_eq(
		expansion.damage_cost_percent_by_level.slice(0, 3), [15.0, 20.0, 25.0] as Array[float]
	)
	var vortex := _catalog.get_support_rune(&"vortex")
	assert_eq(vortex.cooldown_cost_percent_by_level.slice(0, 3), [10.0, 10.0, 10.0] as Array[float])
	for rune_id: StringName in [&"lens", &"lingering", &"pulsing"]:
		var rune := _catalog.get_support_rune(rune_id)
		assert_eq(
			rune.damage_cost_percent_by_level.slice(0, 3), [0.0, 0.0, 0.0] as Array[float], rune_id
		)
		assert_eq(
			rune.cooldown_cost_percent_by_level.slice(0, 3),
			[0.0, 0.0, 0.0] as Array[float],
			rune_id
		)
