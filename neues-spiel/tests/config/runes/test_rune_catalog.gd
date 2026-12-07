extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5, Etappe 2): der Runen-Katalog. Erwartete Werte aus der Tabelle
# in PRD 5.4 (Richtwerte): Geschosszahl und Winkel, Durchschlag, Explosion, Tempo, Schaden, Preis.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const SUPPORT_IDS: Array[StringName] = [
	&"multi_projectile",
	&"pierce",
	&"fire_ring",
	&"burst",
	&"swift_projectiles",
	&"heavy_ember",
	&"rapid_fire",
	&"frost_conversion",
	&"lightning_conversion",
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
	&"blood_magic",
	&"storm_step",
	&"cold_precision",
	&"all_on_crit",
	&"life_spring",
	# PRD Zauber, Auslöser, Runenwörter 4.6 (Etappe 2): die Kanal-Runen.
	&"focus_beam",
	&"split_beam",
	# Etappe 3: die Begleiter-Runen.
	&"pack",
	&"burnout",
	# Etappe 4: die Fallen-Rune und zwei Geschoss-Runen.
	&"chain_fuse",
	&"pull",
	&"delayed_blast",
	# Etappe 11: die auslösenden Runen für jeden Zauber.
	&"reverb",
	&"death_spark",
	&"overcharge",
]
## Die Runen für Kette und Geschosse (PRD Kettenblitz/Pulsschlag 6, Etappe 7), für Flächen und
## Auren (Etappe 8) und die Tausch-Runen (Etappe 9): Sie zählen vorerst nicht zur Spielerstärke und
## fallen seltener als die älteren Runen (Gewicht 0,6 statt 1).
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
	&"blood_magic",
	&"storm_step",
	&"cold_precision",
	&"all_on_crit",
	&"life_spring",
	# PRD Zauber, Auslöser, Runenwörter 4.6 (Etappe 4): Sog und Zeitzünder.
	&"pull",
	&"delayed_blast",
	# Etappe 11 (PRD 5.4): Widerhall, Todesfunke und Überladung.
	&"reverb",
	&"death_spark",
	&"overcharge",
]
## Die Kanal-Runen (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 2): Sie zählen nicht zur
## Spielerstärke und fallen halb so oft wie die übrigen Runen der Zauber (Gewicht 0,3), damit ein
## Feuerball-Spieler weiter so oft eine passende Rune findet (`test_rune_drop`).
const CHANNEL_RUNE_IDS: Array[StringName] = [&"focus_beam", &"split_beam"]
## Die Begleiter-Runen (Etappe 3) und die Fallen-Rune Kettenzündung (Etappe 4): Sie zählen nicht zur
## Spielerstärke. Seit dem Shop-Umbau (07.12.) fallen sie selten (0,3) statt beim Händler.
const COMPANION_RUNE_IDS: Array[StringName] = [&"pack", &"burnout", &"chain_fuse"]
## Die Wechsel-Runen (PRD Elemente und Zustände 7): Sie zählen nicht zur Spielerstärke.
const CONVERSION_IDS: Array[StringName] = [&"frost_conversion", &"lightning_conversion"]

var _content: GameContent
var _catalog: RuneCatalog


func before_all() -> void:
	_content = load(SaveFixture.GAME_CONTENT_PATH) as GameContent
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


func test_the_catalog_is_valid_and_part_of_the_content() -> void:
	assert_eq(_catalog.validate(), [] as Array[String])
	assert_same(_content.runes, _catalog)
	assert_eq(_content.validate(), [] as Array[String])
	assert_eq(_catalog.config.max_level, 3)
	assert_eq(_catalog.config.runes_per_merge, 3)


func test_there_is_one_skill_rune_for_the_start_ability() -> void:
	var skill_rune := _catalog.get_skill_rune(&"fireball")
	assert_eq(skill_rune.ability_id, DungeonAbility.BASE_ABILITY)
	assert_eq(skill_rune.display_name, "Feuerball")
	assert_eq(_content.staff_config.starter_skill_rune_id, skill_rune.id)


# PRD Kettenblitz/Pulsschlag 5.1, Etappe 3: die Fertigkeits-Rune Kettenblitz. Ihre Kennung ist die
# Quelle seiner Treffer (Kills je Zauber, später sein Talentbaum).
func test_the_chain_lightning_rune_casts_the_chain_lightning() -> void:
	assert_eq(_catalog.skill_runes.size(), 7)
	var skill_rune := _catalog.get_skill_rune(&"chain_lightning")
	assert_not_null(skill_rune)
	assert_eq(skill_rune.ability_id, DungeonAbility.Id.CHAIN_LIGHTNING)
	assert_eq(skill_rune.display_name, "Kettenblitz")
	assert_eq(skill_rune.id, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	assert_eq(DungeonAbility.get_source_id(skill_rune.ability_id), skill_rune.id)
	assert_ne(skill_rune.accent_color, _catalog.get_skill_rune(&"fireball").accent_color)


# PRD Kettenblitz/Pulsschlag 5.2, Etappe 4: die Fertigkeits-Rune Pulsschlag mit eigener
# Akzentfarbe (Regel 14: tiefes Glutrot, anders als das Orange des Feuerballs).
func test_the_pulse_rune_casts_the_pulse() -> void:
	var skill_rune := _catalog.get_skill_rune(&"pulse")
	assert_not_null(skill_rune)
	assert_eq(skill_rune.ability_id, DungeonAbility.Id.PULSE)
	assert_eq(skill_rune.display_name, "Pulsschlag")
	assert_eq(skill_rune.id, AbilityHit.SOURCE_PULSE)
	assert_eq(DungeonAbility.get_source_id(skill_rune.ability_id), skill_rune.id)
	for other: StringName in [&"fireball", &"chain_lightning"]:
		assert_ne(skill_rune.accent_color, _catalog.get_skill_rune(other).accent_color)
	# Projektil-Runen passen nicht zu ihm, allgemeine schon.
	var pulse_tags := _content.dungeon.abilities.pulse.traits.tags
	assert_false(_catalog.get_support_rune(&"pierce").fits_tags(pulse_tags))
	assert_true(_catalog.get_support_rune(&"heavy_ember").fits_tags(pulse_tags))


func test_a_skill_rune_must_cast_a_start_spell() -> void:
	var skill_rune := _catalog.get_skill_rune(&"chain_lightning").duplicate() as SkillRuneDef
	assert_eq(skill_rune.validate(), [] as Array[String])

	skill_rune.ability_id = DungeonAbility.Id.FIREWAVE

	assert_eq(skill_rune.validate(), ["ability_id muss ein Start-Zauber sein."] as Array[String])


func test_projectile_runes_do_not_fit_the_chain_lightning() -> void:
	var chain_tags := _content.dungeon.abilities.chain_lightning.traits.tags
	assert_false(_catalog.get_support_rune(&"pierce").fits_tags(chain_tags))
	assert_true(_catalog.get_support_rune(&"heavy_ember").fits_tags(chain_tags))


func test_there_are_twenty_four_support_runes_with_six_levels() -> void:
	var ids: Array[StringName] = []
	for rune in _catalog.support_runes:
		ids.append(rune.id)
		# PRD Barriere/Schwarzglut/Verderben 6.3: Werte für die wirkenden Stufen 1 bis 6.
		assert_eq(rune.effects_by_level.size(), 6, rune.id)
		assert_true(rune.accent_color.a > 0.0, rune.id)
		if (
			CONVERSION_IDS.has(rune.id)
			or SPELL_RUNE_IDS.has(rune.id)
			or CHANNEL_RUNE_IDS.has(rune.id)
			or COMPANION_RUNE_IDS.has(rune.id)
		):
			continue
		# Etappe 9 (PRD 9.2): in der Simulation gemessen; jeder Faktor liegt höchstens 5 Punkte vom
		# Zielwert seiner Stufe (1,10 / 1,18 / 1,28) und steigt mit der Stufe.
		var targets: Array[float] = [1.1, 1.18, 1.28]
		for level_index in targets.size():
			assert_almost_eq(
				rune.power_dps_factor_by_level[level_index],
				targets[level_index],
				0.05 + 0.0001,
				"%s Stufe %d" % [rune.id, level_index + 1]
			)
		assert_lt(rune.power_dps_factor_by_level[0], rune.power_dps_factor_by_level[1], rune.id)
		assert_lt(rune.power_dps_factor_by_level[1], rune.power_dps_factor_by_level[2], rune.id)
	assert_eq(ids, SUPPORT_IDS)


func test_the_conversion_runes_swap_the_element_and_strengthen_its_condition() -> void:
	# PRD 7: Stufe 1 wechselt das Element, Stufe 2 und 3 geben +15 / +30 % Zustandsstärke dazu.
	# Kein Preis, passt zu allen, zählt nicht zur Spielerstärke (Faktor 1), Akzentfarbe des Elements.
	var elements: Dictionary[StringName, Element.Kind] = {
		&"frost_conversion": Element.Kind.FROST,
		&"lightning_conversion": Element.Kind.LIGHTNING,
	}
	for rune_id in CONVERSION_IDS:
		var rune := _catalog.get_support_rune(rune_id)
		var bonuses: Array[float] = []
		for level: int in [1, 2, 3]:
			var tally := _tally(rune_id, level)
			assert_eq(tally.converted_element, elements[rune_id], "%s Stufe %d" % [rune_id, level])
			bonuses.append(tally.status_power_bonus_percent)
		assert_eq(bonuses, [0.0, 15.0, 30.0] as Array[float], rune_id)
		assert_eq(rune.required_tags, 0, rune_id)
		assert_eq(
			rune.damage_cost_percent_by_level.slice(0, 3), [0.0, 0.0, 0.0] as Array[float], rune_id
		)
		assert_eq(
			rune.cooldown_cost_percent_by_level.slice(0, 3),
			[0.0, 0.0, 0.0] as Array[float],
			rune_id
		)
		assert_eq(
			rune.power_dps_factor_by_level.slice(0, 3), [1.0, 1.0, 1.0] as Array[float], rune_id
		)
		assert_eq(
			rune.accent_color,
			_content.element_config.get_element(elements[rune_id]).accent_color,
			rune_id
		)


func test_the_conversion_runes_drop_as_often_as_the_others() -> void:
	var weights := _catalog.drops.weights
	for rune_id in SUPPORT_IDS:
		if (
			SPELL_RUNE_IDS.has(rune_id)
			or CHANNEL_RUNE_IDS.has(rune_id)
			or COMPANION_RUNE_IDS.has(rune_id)
		):
			continue
		assert_eq(weights.get(rune_id, 0.0), weights[&"pierce"], rune_id)
	# PRD Kettenblitz/Pulsschlag 6, Etappe 9: Alle 15 neuen Runen fallen, je mit Gewicht 0,6 (die
	# älteren 1,0), damit ein Spieler mit dem Feuerball weiter seine Runen findet (NOTES).
	# Seit dem Shop-Umbau (07.12.) fallen auch die Begleiter- und Fallen-Runen (0,3) und die
	# Auslöser-Runen.
	assert_eq(weights.size(), SUPPORT_IDS.size() + _catalog.trigger_runes.size())
	for rune_id in COMPANION_RUNE_IDS:
		assert_almost_eq(weights.get(rune_id, 0.0), 0.3, 0.0001, rune_id)
	for rune_id in SPELL_RUNE_IDS:
		assert_almost_eq(weights.get(rune_id, 0.0), 0.6, 0.0001, rune_id)


func test_only_the_skill_rune_names_its_spell() -> void:
	for rune in _catalog.support_runes:
		var text := (rune.display_name + " " + rune.description).to_lower()
		assert_false(text.contains("feuerball"), rune.id)


func test_multi_projectile_adds_fans_and_costs_damage() -> void:
	assert_eq(_plan_angles(&"multi_projectile", 1), [-30.0, 0.0, 30.0] as Array[float])
	assert_eq(_plan_angles(&"multi_projectile", 2), [-60.0, -30.0, 0.0, 30.0, 60.0] as Array[float])
	assert_eq(_plan_angles(&"multi_projectile", 3), [-40.0, -20.0, 0.0, 20.0, 40.0] as Array[float])
	var rune := _catalog.get_support_rune(&"multi_projectile")
	# Richtwert des PRDs: −30 / −40 / −30 %; in Etappe 9 auf die Zielwerte eingestellt.
	assert_eq(rune.damage_cost_percent_by_level.slice(0, 3), [47.0, 50.0, 55.0] as Array[float])


func test_pierce_goes_through_one_to_three_more_enemies() -> void:
	for level: int in [1, 2, 3]:
		assert_eq(_tally(&"pierce", level).pierce_hit_limit, level)
	# Das PRD sah keinen Preis vor; ohne ihn lag die Rune in der Messung weit über dem Zielwert.
	assert_eq(
		_catalog.get_support_rune(&"pierce").damage_cost_percent_by_level.slice(0, 3),
		[23.0, 24.0, 21.0] as Array[float]
	)


func test_fire_ring_adds_two_four_and_seven_directions() -> void:
	assert_eq(_plan_angles(&"fire_ring", 1), [-45.0, 0.0, 45.0] as Array[float])
	assert_eq(_plan_angles(&"fire_ring", 2), [-90.0, -45.0, 0.0, 45.0, 90.0] as Array[float])
	assert_eq(
		_plan_angles(&"fire_ring", 3),
		[-135.0, -90.0, -45.0, 0.0, 45.0, 90.0, 135.0, 180.0] as Array[float]
	)
	var rune := _catalog.get_support_rune(&"fire_ring")
	# Richtwert des PRDs: −25 / −35 / −45 %; in Etappe 9 auf die Zielwerte eingestellt.
	assert_eq(rune.damage_cost_percent_by_level.slice(0, 3), [41.0, 44.0, 45.0] as Array[float])


func test_burst_explodes_with_half_damage_in_a_growing_radius() -> void:
	var radii: Array[float] = []
	for level: int in [1, 2, 3]:
		var tally := _tally(&"burst", level)
		radii.append(tally.explosion_radius_px)
		assert_eq(tally.explosion_damage_multiplier, 0.5)
	assert_eq(radii, [60.0, 75.0, 90.0] as Array[float])
	# Das PRD sah keinen Preis vor; in Etappe 9 auf die Zielwerte eingestellt.
	assert_eq(
		_catalog.get_support_rune(&"burst").damage_cost_percent_by_level.slice(0, 3),
		[34.0, 33.0, 30.0] as Array[float]
	)


func test_swift_projectiles_are_faster_and_hit_harder() -> void:
	var speeds: Array[float] = []
	var damages: Array[float] = []
	for level: int in [1, 2, 3]:
		var tally := _tally(&"swift_projectiles", level)
		speeds.append(tally.projectile_speed_bonus_percent)
		damages.append(tally.damage_bonus_percent)
	assert_eq(speeds, [30.0, 45.0, 60.0] as Array[float])
	assert_eq(damages, [8.0, 14.0, 20.0] as Array[float])


func test_heavy_ember_hits_harder_and_costs_cooldown() -> void:
	var damages: Array[float] = []
	for level: int in [1, 2, 3]:
		damages.append(_tally(&"heavy_ember", level).damage_bonus_percent)
	assert_eq(damages, [30.0, 45.0, 60.0] as Array[float])
	var rune := _catalog.get_support_rune(&"heavy_ember")
	assert_eq(rune.cooldown_cost_percent_by_level.slice(0, 3), [15.0, 20.0, 25.0] as Array[float])
	assert_eq(rune.required_tags, 0, "passt zu jeder Fertigkeit")


func test_rapid_fire_shortens_the_cooldown_and_costs_damage() -> void:
	var factors: Array[float] = []
	for level: int in [1, 2, 3]:
		factors.append(_tally(&"rapid_fire", level).cooldown_multiplier)
	assert_almost_eq(factors[0], 0.8, 0.0001)
	assert_almost_eq(factors[1], 0.7, 0.0001)
	assert_almost_eq(factors[2], 0.6, 0.0001)
	var rune := _catalog.get_support_rune(&"rapid_fire")
	# Richtwert des PRDs: −10 / −15 / −20 %; in Etappe 9 auf die Zielwerte eingestellt.
	assert_eq(rune.damage_cost_percent_by_level.slice(0, 3), [5.0, 10.0, 16.0] as Array[float])


func test_projectile_runes_need_the_projectile_tag() -> void:
	for rune_id: StringName in [
		&"multi_projectile", &"pierce", &"fire_ring", &"burst", &"swift_projectiles"
	]:
		assert_eq(_catalog.get_support_rune(rune_id).required_tags, AbilityTag.Tag.PROJECTILE)


func test_every_rune_is_a_stackable_one_cell_item_of_the_content() -> void:
	var item_ids: Array[String] = [
		"skill_rune_fireball",
		"skill_rune_chain_lightning",
		"skill_rune_pulse",
		"skill_rune_frost_lance",
		"skill_rune_ember_beam",
		"skill_rune_ember_spirits",
		"skill_rune_rune_mine",
	]
	for rune_id in SUPPORT_IDS:
		for level: int in [1, 2, 3]:
			item_ids.append("rune_%s_%d" % [rune_id, level])
	assert_eq(_catalog.get_item_ids(), item_ids)
	for item_id in item_ids:
		var item := _content.get_item(item_id) as RuneItemDef
		assert_not_null(item, item_id)
		if item == null:
			continue
		assert_eq(item.validate(), [] as Array[String], item_id)
		assert_eq(item.get_shape().get_cells().size(), 1, item_id)
		assert_eq(ItemCategory.of(item), ItemCategory.Kind.MATERIAL, item_id)
	var pierce := _content.get_item("rune_pierce_2") as RuneItemDef
	assert_eq(pierce.support_rune.id, &"pierce")
	assert_eq(pierce.level, 2)
	assert_eq(pierce.display_name, "Durchbohren (Stufe 2)")
	assert_true((_content.get_item("skill_rune_fireball") as RuneItemDef).is_skill_rune())
