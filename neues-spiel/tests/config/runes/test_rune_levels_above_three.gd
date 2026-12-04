extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.3, Etappe 4): Runenstufen über 3. Als Item gibt es
# höchstens Stufe 4, wirken kann eine Rune bis Stufe 6. Jede Rune setzt ihre Reihe für Stufe 4 bis 6
# mit dem Schritt von Stufe 2 auf 3 fort (Wirkung und Preis); Mehrfachprojektile und Feuerring haben
# eine eigene Regel (NOTES). Erwartete Werte aus der Config nachgerechnet.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
## Runen mit eigener Regel für Stufe 4 bis 6 (sie stehen unten einzeln).
const OWN_RULE_IDS: Array[StringName] = [&"multi_projectile", &"fire_ring"]
## Werte, die die Reihe nicht fortsetzen, weil ihr Effekt eine Obergrenze hat: Schnelle Geschosse
## Stufe 6 hätte +105 % Tempo, `ProjectileSpeedBonusEffect` erlaubt höchstens 100 %.
const CAPPED_VALUES: Dictionary[String, float] = {
	"swift_projectiles Stufe 6: effects[0]: percent": 100.0,
}
const CLOSE_ENOUGH: float = 0.0001

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = load(CATALOG_PATH) as RuneCatalog


func _tally(rune_id: StringName, level: int) -> AbilityEffectTally:
	var effects: Array[AbilityUpgradeEffect] = [
		_catalog.get_support_rune(rune_id).get_effect(level)
	]
	return AbilityEffectTally.from_effects(effects)


func _plan_angles(rune_id: StringName, level: int) -> Array[float]:
	var angles: Array[float] = []
	for plan in AbilityStats.build_projectile_plans(_tally(rune_id, level)):
		angles.append(plan.angle_offset_deg)
	angles.sort()
	return angles


func test_items_go_up_to_level_four_and_runes_work_up_to_level_six() -> void:
	var config := _catalog.config
	assert_eq(config.max_level, 3, "Verschmelzen bis Stufe 3")
	assert_eq(config.max_item_level, 4)
	assert_eq(config.max_effective_level, 6)
	assert_eq(_catalog.validate(), [] as Array[String])


func test_the_config_keeps_its_levels_in_order() -> void:
	var config := RuneConfig.new()
	assert_eq(config.validate(), [] as Array[String])
	config.max_item_level = 2
	assert_string_contains(" ".join(config.validate()), "max_item_level")
	config.max_item_level = 4
	config.max_effective_level = 3
	assert_string_contains(" ".join(config.validate()), "max_effective_level")


func test_every_support_rune_has_six_levels_with_the_power_of_level_three_above_it() -> void:
	# Spielerstärke (PRD 6.3): Stufe 4 bis 6 tragen vorerst den Faktor von Stufe 3.
	for rune in _catalog.support_runes:
		assert_eq(rune.effects_by_level.size(), 6, rune.id)
		assert_eq(rune.damage_cost_percent_by_level.size(), 6, rune.id)
		assert_eq(rune.cooldown_cost_percent_by_level.size(), 6, rune.id)
		assert_eq(rune.power_dps_factor_by_level.size(), 6, rune.id)
		for level in range(4, 7):
			assert_eq(
				rune.get_power_dps_factor(level),
				rune.get_power_dps_factor(3),
				"%s Stufe %d" % [rune.id, level]
			)


func test_a_rune_with_only_three_levels_is_invalid() -> void:
	var rune := _catalog.get_support_rune(&"pierce").duplicate() as SupportRuneDef
	rune.effects_by_level = rune.effects_by_level.slice(0, 3)

	assert_string_contains(" ".join(rune.validate(6)), "effects_by_level braucht 6")


func test_the_prices_continue_with_the_step_from_level_two_to_three() -> void:
	for rune in _catalog.support_runes:
		_assert_list_continues(rune.damage_cost_percent_by_level, "%s Schaden" % rune.id)
		_assert_list_continues(rune.cooldown_cost_percent_by_level, "%s Abklingzeit" % rune.id)


func test_the_effects_continue_with_the_step_from_level_two_to_three() -> void:
	for rune in _catalog.support_runes:
		if OWN_RULE_IDS.has(rune.id):
			continue
		for level in range(4, 7):
			_assert_continues(
				rune.get_effect(2),
				rune.get_effect(3),
				rune.get_effect(level),
				level - 3,
				"%s Stufe %d" % [rune.id, level]
			)


func test_the_examples_of_the_prd() -> void:
	# PRD 6.3: Durchbohren +4/+5/+6, Schwere Glut +75/+90/+105 % (Abklingzeit +30/+35/+40 %),
	# Schnellfeuer −50/−60/−70 % Abklingzeit, Verzweigung +4/+5/+6, Frostwechsel +45/+60/+75 %.
	# Schnellfeuer kostet in der Config auf Stufe 3 16 % Schaden (nicht 20 % wie im PRD): Schritt 6.
	var pierce: Array[int] = []
	var heavy: Array[float] = []
	var jumps: Array[int] = []
	var frost: Array[float] = []
	var rapid_factors: Array[float] = []
	for level in range(4, 7):
		pierce.append(_tally(&"pierce", level).pierce_hit_limit)
		heavy.append(_tally(&"heavy_ember", level).damage_bonus_percent)
		jumps.append(_tally(&"branching", level).chain_shape.extra_jumps)
		frost.append(_tally(&"frost_conversion", level).status_power_bonus_percent)
		rapid_factors.append(_tally(&"rapid_fire", level).cooldown_multiplier)
	assert_eq(pierce, [4, 5, 6] as Array[int])
	assert_eq(heavy, [75.0, 90.0, 105.0] as Array[float])
	assert_eq(jumps, [4, 5, 6] as Array[int])
	assert_eq(frost, [45.0, 60.0, 75.0] as Array[float])
	var expected_factors: Array[float] = [0.5, 0.4, 0.3]
	for index in expected_factors.size():
		assert_almost_eq(rapid_factors[index], expected_factors[index], CLOSE_ENOUGH)
	assert_eq(
		_catalog.get_support_rune(&"heavy_ember").cooldown_cost_percent_by_level.slice(3),
		[30.0, 35.0, 40.0] as Array[float]
	)
	assert_eq(
		_catalog.get_support_rune(&"rapid_fire").damage_cost_percent_by_level.slice(3),
		[22.0, 28.0, 34.0] as Array[float]
	)


func test_multi_projectile_adds_a_pair_per_level_twenty_degrees_further_out() -> void:
	# PRD 6.3: +6 / +8 / +10. Stufe 3 schießt Paare im Abstand von 20° (±20°, ±40°); jede Stufe
	# darüber legt ein Paar 20° weiter außen dazu.
	assert_eq(
		_plan_angles(&"multi_projectile", 4),
		[-60.0, -40.0, -20.0, 0.0, 20.0, 40.0, 60.0] as Array[float]
	)
	assert_eq(_tally(&"multi_projectile", 5).extra_projectile_count, 8)
	assert_eq(_plan_angles(&"multi_projectile", 5).back(), 80.0)
	assert_eq(_tally(&"multi_projectile", 6).extra_projectile_count, 10)
	assert_eq(_plan_angles(&"multi_projectile", 6).front(), -100.0)


func test_fire_ring_closes_the_gaps_between_its_eight_directions() -> void:
	# Stufe 1 / 2 / 3 schalten 1 / 2 / 4 Stufen des Rings frei (Schritt 2); Stufe 3 deckt die acht
	# Richtungen im 45°-Raster ab. Stufe 4 und 5 füllen die Lücken dazwischen (22,5°-Raster, erst
	# vorn), Stufe 6 verdichtet vorn weiter (±11,25°, ±33,75°): 11 / 15 / 19 zusätzliche Geschosse.
	assert_eq(AbilityStats.build_projectile_plans(_tally(&"fire_ring", 4)).size() - 1, 11)
	var full_ring: Array[float] = []
	for step in range(-7, 9):
		full_ring.append(22.5 * step)
	assert_eq(_plan_angles(&"fire_ring", 5), full_ring)
	var level_six := _plan_angles(&"fire_ring", 6)
	assert_eq(level_six.size() - 1, 19)
	for angle: float in [-33.75, -11.25, 11.25, 33.75]:
		assert_true(level_six.has(angle), str(angle))


## Die Werte für Stufe 4 bis 6 (Index 3 bis 5) setzen die Reihe mit dem Schritt von Stufe 2 auf 3
## fort.
func _assert_list_continues(values: Array[float], label: String) -> void:
	var step := values[2] - values[1]
	for level in range(4, 7):
		assert_almost_eq(
			values[level - 1],
			values[2] + step * (level - 3),
			CLOSE_ENOUGH,
			"%s Stufe %d" % [label, level]
		)


## Jede Zahl von `later` ist die von `third` plus `steps` mal den Schritt von `second` auf
## `third`; zusammengesetzte Effekte und Unter-Resources Stück für Stück (Farben bleiben gleich).
func _assert_continues(
	second: Resource, third: Resource, later: Resource, steps: int, label: String
) -> void:
	assert_eq(later.get_script(), third.get_script(), label)
	for property: Dictionary in third.get_property_list():
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var property_name: String = property["name"]
		var path := "%s: %s" % [label, property_name]
		match int(property["type"]):
			TYPE_INT, TYPE_FLOAT:
				var third_value := float(third.get(property_name))
				var step := third_value - float(second.get(property_name))
				var expected: float = CAPPED_VALUES.get(path, third_value + step * steps)
				assert_almost_eq(float(later.get(property_name)), expected, CLOSE_ENOUGH, path)
			TYPE_COLOR:
				assert_eq(later.get(property_name), third.get(property_name), path)
			TYPE_OBJECT:
				var inner := third.get(property_name) as Resource
				if inner != null:
					_assert_continues(
						second.get(property_name) as Resource,
						inner,
						later.get(property_name) as Resource,
						steps,
						path
					)
			TYPE_ARRAY:
				var third_list: Array = third.get(property_name)
				var second_list: Array = second.get(property_name)
				var later_list: Array = later.get(property_name)
				assert_eq(later_list.size(), third_list.size(), path)
				for index in mini(later_list.size(), third_list.size()):
					_assert_continues(
						second_list[index],
						third_list[index],
						later_list[index],
						steps,
						"%s[%d]" % [path, index]
					)
