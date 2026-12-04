extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.3/6.4, Etappe 8): die Stufen-Zuschläge der
# zweischneidigen Boni. Aderlass hebt seine Rune um 1, die Leitrune nur den rechten Nachbarn (sie
# selbst wirkt nicht, im letzten Platz tut sie nichts), die Einzelgängerin +2 allein und −1 sonst
# (mindestens Stufe 1). Glaskern und Gefräßig zählen wie zwei Kopien (Wirkung und Preis doppelt).
# Alles stapelt frei bis zum Deckel `RuneConfig.max_effective_level` (6). Zur Spielerstärke
# zählen die Boni nicht.

const TOLERANCE: float = 0.0001

var _content: GameContent
var _store: CorruptedRunes


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_store = CorruptedRunes.create_empty()


func _piece(rune_id: StringName, level: int, bonus_id: StringName) -> SocketedRune:
	var instance_id := _store.next_instance_id()
	_store = _store.with_new_rune(rune_id, level, bonus_id, Element.Kind.NONE)
	return SocketedRune.create(rune_id, level, instance_id)


## Ein Stab ohne Eigenschaft (Todesritter-Stab ohne Eigenschaft) als Meisterwerk.
func _plain_staff() -> StaffItemDef:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	return staff


## Der Kupferstab des Lehrmeisters.
func _mentor_staff() -> StaffItemDef:
	return _content.get_item("copper_staff") as StaffItemDef


func _slots(staff: StaffItemDef) -> int:
	return StaffRules.support_slot_count_for(
		staff, ItemQuality.Tier.MASTERWORK, _content.staff_config
	)


func _loadout(
	staff: StaffItemDef, supports: Dictionary[int, SocketedRune], skill := &"fireball"
) -> StaffLoadout:
	var outcome := StaffLoadout.build(
		staff,
		ItemQuality.Tier.MASTERWORK,
		StaffRuneSet.create(skill, supports),
		_content,
		"",
		_store
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _rune_in(loadout: StaffLoadout, slot_index: int) -> LoadoutRune:
	for loadout_rune in loadout.runes:
		if loadout_rune.slot_index == slot_index:
			return loadout_rune
	return null


func _tally(loadout: StaffLoadout) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(loadout.effects)


func test_bloodletting_lifts_its_own_rune_by_one() -> void:
	var loadout := _loadout(_plain_staff(), {0: _piece(&"pierce", 2, &"bloodletting")})

	var pierce := _rune_in(loadout, 0)
	assert_eq(pierce.level, 3)
	assert_eq(pierce.level_derivation.bonuses.size(), 1)
	assert_eq(pierce.level_derivation.bonuses[0].source, RuneLevelBonus.Source.CORRUPTION)
	assert_eq(pierce.level_derivation.bonuses[0].source_name, "Aderlass")
	assert_eq(_tally(loadout).pierce_hit_limit, 3)


func test_the_guide_rune_lifts_only_its_right_neighbour() -> void:
	assert_gte(_slots(_plain_staff()), 3)
	var loadout := _loadout(
		_plain_staff(),
		{
			0: SocketedRune.create(&"heavy_ember", 1),
			1: _piece(&"swift_projectiles", 2, &"guide_rune"),
			2: SocketedRune.create(&"pierce", 1),
		}
	)

	assert_eq(_rune_in(loadout, 0).level, 1, "links bleibt")
	assert_eq(_rune_in(loadout, 2).level, 2, "rechts daneben +1")
	var guided := _rune_in(loadout, 2).level_derivation.bonuses
	assert_eq(guided.size(), 1)
	assert_eq(guided[0].source, RuneLevelBonus.Source.GUIDE_RUNE)
	var guide := _rune_in(loadout, 1)
	assert_true(guide.is_guide)
	assert_false(guide.is_active, "die Leitrune wirkt selbst nicht")
	assert_eq(guide.level, 2, "ihre eigene Stufe hebt sie nicht")
	var plain := _loadout(
		_plain_staff(),
		{0: SocketedRune.create(&"heavy_ember", 1), 2: SocketedRune.create(&"pierce", 1)}
	)
	assert_eq(
		_tally(loadout).projectile_speed_bonus_percent, _tally(plain).projectile_speed_bonus_percent
	)


func test_the_guide_rune_in_the_last_slot_does_nothing() -> void:
	var last := _slots(_plain_staff()) - 1
	var loadout := _loadout(
		_plain_staff(),
		{0: SocketedRune.create(&"pierce", 1), last: _piece(&"heavy_ember", 1, &"guide_rune")}
	)

	assert_eq(_rune_in(loadout, 0).level, 1)
	assert_true(_rune_in(loadout, 0).level_derivation.bonuses.is_empty())


func test_a_guide_rune_never_converts_the_element() -> void:
	var loadout := _loadout(
		_plain_staff(),
		{0: _piece(&"frost_conversion", 1, &"guide_rune"), 1: SocketedRune.create(&"pierce", 1)}
	)

	assert_eq(loadout.converted_element, Element.Kind.NONE)
	assert_eq(_rune_in(loadout, 1).level, 2)


func test_the_loner_alone_works_two_levels_higher() -> void:
	var loadout := _loadout(_plain_staff(), {1: _piece(&"pierce", 2, &"loner")})

	assert_eq(_rune_in(loadout, 1).level, 4)


func test_the_loner_with_company_works_one_level_lower_but_at_least_one() -> void:
	var crowded := _loadout(
		_plain_staff(),
		{0: _piece(&"pierce", 3, &"loner"), 1: SocketedRune.create(&"heavy_ember", 1)}
	)
	assert_eq(_rune_in(crowded, 0).level, 2)
	var lowest := _loadout(
		_plain_staff(),
		{0: _piece(&"pierce", 1, &"loner"), 1: SocketedRune.create(&"heavy_ember", 1)}
	)
	assert_eq(_rune_in(lowest, 0).level, 1)
	assert_eq(_rune_in(lowest, 0).level_derivation.uncapped_level, 0)


func test_a_guide_rune_counts_as_company_for_the_loner() -> void:
	var loadout := _loadout(
		_plain_staff(),
		{0: _piece(&"heavy_ember", 1, &"guide_rune"), 1: _piece(&"pierce", 2, &"loner")}
	)

	# −1 der Einzelgängerin, +1 der Leitrune links daneben.
	assert_eq(_rune_in(loadout, 1).level, 2)


func test_level_six_examples_of_the_prd() -> void:
	var mentor := _mentor_staff()
	assert_gte(_slots(mentor), 2, "Lehrmeister als Meisterwerk hat zwei Plätze")
	# Stufe 3 mit Aderlass + Leitrune + Lehrmeister = 6.
	var bled := _loadout(
		mentor,
		{0: _piece(&"heavy_ember", 1, &"guide_rune"), 1: _piece(&"pierce", 3, &"bloodletting")}
	)
	assert_eq(_rune_in(bled, 1).level, 6)
	assert_eq(_rune_in(bled, 1).level_derivation.bonuses.size(), 3)
	assert_eq(_tally(bled).pierce_hit_limit, 6)
	# Stufe 4 (überladen) + Leitrune + Lehrmeister = 6.
	var overloaded := _loadout(
		mentor, {0: _piece(&"heavy_ember", 1, &"guide_rune"), 1: _piece(&"pierce", 4, &"")}
	)
	assert_eq(_rune_in(overloaded, 1).level, 6)
	# Einzelgängerin Stufe 3 allein + Lehrmeister = 6.
	var alone := _loadout(mentor, {0: _piece(&"pierce", 3, &"loner")})
	assert_eq(_rune_in(alone, 0).level, 6)


func test_above_level_six_the_rune_works_as_six() -> void:
	# Überladen 4 + Einzelgängerin geht nicht (ein Ausgang je Rune); Stufe 4 im Lehrmeister mit
	# zwei Leitrunen-Ketten geht auch nicht. Daher: Aderlass 3 + Leitrune + Lehrmeister + stärkerer
	# Lehrmeister (+2) = 7.
	var mentor := _mentor_staff().duplicate() as StaffItemDef
	var stronger := mentor.staff_trait.duplicate() as StaffTraitRuneLevelBonus
	stronger.level_bonus = 2
	mentor.staff_trait = stronger
	var loadout := _loadout(
		mentor,
		{0: _piece(&"heavy_ember", 1, &"guide_rune"), 1: _piece(&"pierce", 3, &"bloodletting")}
	)

	var derivation := _rune_in(loadout, 1).level_derivation
	assert_eq(derivation.uncapped_level, 7)
	assert_eq(derivation.effective_level, 6)
	assert_true(derivation.is_capped())


func test_the_level_bonuses_do_not_count_for_the_power() -> void:
	var plain := _loadout(_plain_staff(), {0: SocketedRune.create(&"heavy_ember", 1)})
	var bled := _loadout(_plain_staff(), {0: _piece(&"heavy_ember", 1, &"bloodletting")})
	var voracious := _loadout(_plain_staff(), {0: _piece(&"heavy_ember", 1, &"voracious")})

	assert_almost_eq(bled.power_dps_factor, plain.power_dps_factor, TOLERANCE)
	assert_almost_eq(voracious.power_dps_factor, plain.power_dps_factor, TOLERANCE)


func test_voracious_and_glass_core_count_effect_and_price_twice() -> void:
	var rune := _content.runes.get_support_rune(&"heavy_ember")
	var plain := _loadout(_plain_staff(), {0: SocketedRune.create(&"heavy_ember", 2)})
	for bonus_id: StringName in [&"voracious", &"glass_core"]:
		var doubled := _loadout(_plain_staff(), {0: _piece(&"heavy_ember", 2, bonus_id)})
		assert_eq(_rune_in(doubled, 0).copies, 2, String(bonus_id))
		assert_almost_eq(
			_tally(doubled).damage_bonus_percent,
			2.0 * _tally(plain).damage_bonus_percent,
			TOLERANCE,
			String(bonus_id)
		)
		assert_almost_eq(
			doubled.get_cooldown_cost_percent(),
			2.0 * rune.get_cooldown_cost_percent(2),
			TOLERANCE,
			String(bonus_id)
		)


func test_a_doubled_rune_whose_effect_does_not_stack_pays_its_price_once() -> void:
	# Zielsuche zählt nicht doppelt (es gilt die stärkste Lenkung): Gefräßig verdoppelt dann auch
	# den Preis nicht.
	var plain := _loadout(_plain_staff(), {0: SocketedRune.create(&"seeking", 2)})
	var doubled := _loadout(_plain_staff(), {0: _piece(&"seeking", 2, &"voracious")})

	assert_eq(_rune_in(doubled, 0).copies, 1)
	assert_eq(doubled.effects.size(), plain.effects.size() + 1, "nur der Bonus-Effekt kommt dazu")
	assert_almost_eq(
		_tally(doubled).get_damage_factor(), _tally(plain).get_damage_factor(), TOLERANCE
	)


func test_the_derivation_of_a_staff_without_skill_rune() -> void:
	var rune_set := StaffRuneSet.create(
		&"", {0: _piece(&"heavy_ember", 1, &"guide_rune"), 1: _piece(&"pierce", 2, &"bloodletting")}
	)

	var levels := StaffLoadout.derive_slot_levels(
		_mentor_staff(), _slots(_mentor_staff()), rune_set, _content.runes, _store
	)

	assert_eq(levels[1].effective_level, 5)
	assert_eq(levels[0].effective_level, 2)


func test_the_tooltip_shows_where_the_level_comes_from() -> void:
	var ui := _content.runes.ui
	var loadout := _loadout(
		_mentor_staff(),
		{0: _piece(&"heavy_ember", 1, &"guide_rune"), 1: _piece(&"pierce", 3, &"bloodletting")}
	)

	var text := RuneTexts.describe_level_derivation(_rune_in(loadout, 1).level_derivation, ui)

	assert_eq(text, "Stufe 3 + 1 Lehrmeister + 1 Aderlass + 1 Leitrune = Stufe 6")
	assert_eq(
		RuneTexts.describe_level_derivation(_rune_in(loadout, 0).level_derivation, ui).begins_with(
			"Stufe 1 + 1 Lehrmeister"
		),
		true
	)
	var crowded := _loadout(
		_plain_staff(),
		{0: _piece(&"pierce", 1, &"loner"), 1: SocketedRune.create(&"heavy_ember", 1)}
	)
	assert_eq(
		RuneTexts.describe_level_derivation(_rune_in(crowded, 0).level_derivation, ui),
		"Stufe 1 − 1 Einzelgängerin = Stufe 1"
	)
	var plain := _loadout(_plain_staff(), {0: SocketedRune.create(&"pierce", 1)})
	assert_eq(RuneTexts.describe_level_derivation(_rune_in(plain, 0).level_derivation, ui), "")


func test_the_staff_lines_show_the_levels_and_the_blocked_slot() -> void:
	var rune_set := StaffRuneSet.create(&"fireball", {0: _piece(&"heavy_ember", 1, &"voracious")})

	var lines := RuneTexts.build_staff_lines(
		_plain_staff(),
		ItemQuality.Tier.MASTERWORK,
		rune_set,
		_content,
		_content.runes.ui,
		"",
		_store
	)

	var support := lines[lines.size() - 1]
	assert_true(support.contains(_content.runes.ui.slot_blocked_text), support)
	var bled := StaffRuneSet.create(&"fireball", {0: _piece(&"pierce", 2, &"bloodletting")})
	var bled_lines := RuneTexts.build_staff_lines(
		_plain_staff(), ItemQuality.Tier.MASTERWORK, bled, _content, _content.runes.ui, "", _store
	)
	assert_true(
		bled_lines[bled_lines.size() - 1].contains("wirkt als Stufe 3"),
		bled_lines[bled_lines.size() - 1]
	)


## Alle Werte eines Objekts mit seinen Unter-Objekten als Text (nur Skript-Variablen).
func _fingerprint(value: Variant, depth: int = 0) -> String:
	if depth > 3 or not value is Object or value == null:
		return str(value)
	var parts: PackedStringArray = []
	for property in (value as Object).get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		parts.append(
			"%s=%s" % [property["name"], _fingerprint(value.get(property["name"]), depth + 1)]
		)
	return "{" + ",".join(parts) + "}"


func test_every_rune_that_counts_twice_really_changes_with_a_second_copy() -> void:
	# Glaskern und Gefräßig nehmen zwei Kopien nur, wenn sich die Wirkung stapelt; sonst zahlte die
	# Rune doppelt für nichts.
	for rune in _content.runes.support_runes:
		for level: int in [1, 3, 6]:
			var effect := rune.get_effect(level)
			if not effect.stacks_with_copies():
				continue
			var once := _fingerprint(
				AbilityEffectTally.from_effects([effect] as Array[AbilityUpgradeEffect])
			)
			var twice := _fingerprint(
				AbilityEffectTally.from_effects([effect, effect] as Array[AbilityUpgradeEffect])
			)
			assert_ne(once, twice, "%s Stufe %d" % [rune.id, level])
