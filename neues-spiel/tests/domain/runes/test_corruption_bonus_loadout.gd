extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 7): Die Zusatzboni verderbter Runen wirken auf
# den Zauber der Fertigkeits-Rune im selben Stab. Der `StaffLoadout` gibt je wirkender Rune mit
# Bonus einen `CorruptionBonusEffect`; er trägt den Bonus in `AbilityEffectTally.corruption_shape`
# ein. Entfesselt erlässt der Rune Schadens- und Abklingzeit-Preis und die Abzüge in ihrer Wirkung
# (Radius der Sammellinse, Tempo der Zielsuche). Schildfunke und Blutquell zählen höchstens so oft
# je Sekunde, wie der Bonus sagt. Erwartete Zahlen aus den Configs.

const TOLERANCE: float = 0.0001

var _content: GameContent
var _store: CorruptedRunes
var _corruption: RuneCorruptionConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_corruption = _content.runes.corruption


func before_each() -> void:
	_store = CorruptedRunes.create_empty()


## Ein verderbtes Stück dieser Rune mit diesem Bonus; gibt seine Instanz-ID zurück.
func _piece(
	rune_id: StringName, level: int, bonus_id: StringName, element := Element.Kind.NONE
) -> String:
	var instance_id := _store.next_instance_id()
	_store = _store.with_new_rune(rune_id, level, bonus_id, element)
	return instance_id


## Der Aufbau eines Stabs ohne Eigenschaft mit dieser Fertigkeit und diesen Runen (Platz -> Rune).
func _loadout(skill_id: StringName, supports: Dictionary[int, SocketedRune]) -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	var rune_set := StaffRuneSet.create(skill_id, supports)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, rune_set, _content, "", _store
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _tally(loadout: StaffLoadout) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(loadout.effects)


func _bonus(bonus_id: StringName) -> CorruptionBonusDef:
	return _corruption.get_bonus(bonus_id)


func test_a_working_rune_carries_its_bonus_into_the_spell() -> void:
	var piece := _piece(&"pierce", 2, &"first_strike")
	var loadout := _loadout(&"fireball", {0: SocketedRune.create(&"pierce", 2, piece)})

	var shape := _tally(loadout).corruption_shape

	var first_strike := _bonus(&"first_strike") as FirstStrikeBonusDef
	assert_almost_eq(
		shape.full_life_damage_bonus, first_strike.damage_bonus_percent / 100.0, TOLERANCE
	)
	assert_true(shape.has_any())
	assert_eq(loadout.runes[0].bonus, first_strike)


func test_a_rune_that_does_not_fit_brings_no_bonus() -> void:
	var piece := _piece(&"lens", 2, &"first_strike")
	var loadout := _loadout(&"fireball", {0: SocketedRune.create(&"lens", 2, piece)})

	assert_false(loadout.runes[0].is_active)
	assert_false(_tally(loadout).corruption_shape.has_any())


func test_a_piece_without_bonus_brings_none() -> void:
	var piece := _piece(&"pierce", 4, &"")
	var loadout := _loadout(&"fireball", {0: SocketedRune.create(&"pierce", 4, piece)})

	assert_null(loadout.runes[0].bonus)
	assert_false(_tally(loadout).corruption_shape.has_any())


func test_two_imprints_of_different_elements_both_count() -> void:
	var frost := _piece(&"pierce", 1, &"element_imprint", Element.Kind.FROST)
	var lightning := _piece(&"swift_projectiles", 1, &"element_imprint", Element.Kind.LIGHTNING)
	var loadout := _loadout(
		&"fireball",
		{
			0: SocketedRune.create(&"pierce", 1, frost),
			1: SocketedRune.create(&"swift_projectiles", 1, lightning),
		}
	)

	var shape := _tally(loadout).corruption_shape

	var share := (_bonus(&"element_imprint") as ElementImprintBonusDef).damage_share_percent / 100.0
	assert_almost_eq(shape.imprint_shares[Element.Kind.FROST], share, TOLERANCE)
	assert_almost_eq(shape.imprint_shares[Element.Kind.LIGHTNING], share, TOLERANCE)
	assert_almost_eq(shape.get_total_imprint_share(), 2.0 * share, TOLERANCE)
	assert_eq(shape.get_foreign_imprints(Element.Kind.FROST).keys(), [Element.Kind.LIGHTNING])


func test_unleashed_drops_the_damage_price_of_its_rune() -> void:
	var plain := _loadout(&"fireball", {0: SocketedRune.create(&"pierce", 2)})
	var piece := _piece(&"pierce", 2, &"unleashed")
	var unleashed := _loadout(&"fireball", {0: SocketedRune.create(&"pierce", 2, piece)})

	assert_lt(_tally(plain).get_damage_factor(), 1.0, "Durchbohren kostet Schaden")
	assert_almost_eq(_tally(unleashed).get_damage_factor(), 1.0, TOLERANCE)
	assert_eq(_tally(unleashed).pierce_hit_limit, _tally(plain).pierce_hit_limit, "Wirkung bleibt")


func test_unleashed_drops_the_radius_price_of_the_lens_and_keeps_its_damage() -> void:
	var plain := _loadout(&"pulse", {0: SocketedRune.create(&"lens", 3)})
	var piece := _piece(&"lens", 3, &"unleashed")
	var unleashed := _loadout(&"pulse", {0: SocketedRune.create(&"lens", 3, piece)})

	assert_lt(_tally(plain).area_bonus_percent, 0.0, "die Linse verkleinert die Fläche")
	assert_almost_eq(_tally(unleashed).area_bonus_percent, 0.0, TOLERANCE)
	assert_almost_eq(
		_tally(unleashed).damage_bonus_percent, _tally(plain).damage_bonus_percent, TOLERANCE
	)
	assert_lt(BossFireballBoost.from_effects(plain.effects).area_factor, 1.0)
	assert_almost_eq(BossFireballBoost.from_effects(unleashed.effects).area_factor, 1.0, TOLERANCE)


func test_unleashed_multi_projectiles_keep_the_full_damage_in_fight_and_display() -> void:
	# Fehler 05.12. (Daniel): Mehrfachprojektile Stufe 3 mit Entfesselt im Feuerball-Stab. Der Kampf
	# hatte den vollen Schaden, die Aufschlüsselung im Charakter-Screen zog den Preis trotzdem ab.
	var plain := _loadout(&"fireball", {0: SocketedRune.create(&"multi_projectile", 3)})
	var piece := _piece(&"multi_projectile", 3, &"unleashed")
	var unleashed := _loadout(&"fireball", {0: SocketedRune.create(&"multi_projectile", 3, piece)})

	assert_lt(_tally(plain).get_damage_factor(), 1.0, "ohne Entfesselt kostet die Rune Schaden")
	assert_almost_eq(_tally(unleashed).get_damage_factor(), 1.0, TOLERANCE)
	assert_eq(
		_tally(unleashed).extra_projectile_count,
		_tally(plain).extra_projectile_count,
		"Wirkung bleibt"
	)
	var sources := SkillDamageSources.from_loadout(unleashed, SkillDamageUiConfig.new())
	assert_eq(sources.size(), 1)
	assert_almost_eq(sources[0].price_factor, 1.0, TOLERANCE)


func test_the_damage_display_counts_the_same_price_as_the_fight() -> void:
	# Glaskern zahlt den Preis zweimal; die Aufschlüsselung rechnet wie der Kampf.
	var piece := _piece(&"multi_projectile", 2, &"glass_core")
	var loadout := _loadout(&"fireball", {0: SocketedRune.create(&"multi_projectile", 2, piece)})

	var sources := SkillDamageSources.from_loadout(loadout, SkillDamageUiConfig.new())

	assert_lt(_tally(loadout).damage_price_factor, 1.0)
	assert_almost_eq(sources[0].price_factor, _tally(loadout).damage_price_factor, TOLERANCE)


func test_unleashed_never_changes_the_rune_in_the_catalog() -> void:
	var piece := _piece(&"seeking", 2, &"unleashed")
	var seeking := _content.runes.get_support_rune(&"seeking").get_effect(2) as SeekingEffect
	var price_before := seeking.speed_price_percent

	var loadout := _loadout(&"fireball", {0: SocketedRune.create(&"seeking", 2, piece)})

	var free := loadout.effects[0] as SeekingEffect
	assert_eq(free.speed_price_percent, 0.0)
	assert_eq(free.turn_deg_per_s, seeking.turn_deg_per_s)
	assert_eq(seeking.speed_price_percent, price_before)
	assert_gt(price_before, 0.0)


func test_unleashed_drops_the_cooldown_price() -> void:
	var plain := _loadout(&"chain_lightning", {0: SocketedRune.create(&"fork_strike", 2)})
	var piece := _piece(&"fork_strike", 2, &"unleashed")
	var unleashed := _loadout(
		&"chain_lightning", {0: SocketedRune.create(&"fork_strike", 2, piece)}
	)

	assert_gt(plain.get_cooldown_cost_percent(), 0.0)
	assert_eq(unleashed.get_cooldown_cost_percent(), 0.0)


func test_the_boss_fight_reads_the_bonuses_from_the_same_effects() -> void:
	var piece := _piece(&"pierce", 2, &"big_game_hunter")
	var loadout := _loadout(&"fireball", {0: SocketedRune.create(&"pierce", 2, piece)})

	var boost := BossFireballBoost.from_effects(loadout.effects)

	var hunter := _bonus(&"big_game_hunter") as BigGameHunterBonusDef
	assert_almost_eq(
		boost.corruption_shape.get_target_factor(true),
		1.0 + hunter.strong_damage_bonus_percent / 100.0,
		TOLERANCE
	)


func test_rewards_count_at_most_the_triggers_per_second() -> void:
	var spring := _bonus(&"blood_spring") as BloodSpringBonusDef
	var shape := CorruptionShape.new()
	spring.add_to(shape, Element.Kind.NONE)
	var rewards := CorruptionRewards.new()
	var vitals := PlayerVitals.create(1000.0)
	vitals.take_damage(900.0)

	for trigger_index in spring.max_triggers_per_second + 3:
		rewards.trigger(shape, 100.0 + trigger_index)
	var healed := rewards.pay_out(vitals)

	var expected := 1000.0 * spring.heal_percent / 100.0 * spring.max_triggers_per_second
	assert_almost_eq(healed, expected, TOLERANCE)
	rewards.trigger(shape, 100.0 + rewards.WINDOW_MS)
	assert_almost_eq(rewards.pay_out(vitals), 1000.0 * spring.heal_percent / 100.0, TOLERANCE)


func test_the_shield_spark_fills_the_barrier_but_never_without_one() -> void:
	var spark := _bonus(&"shield_spark") as ShieldSparkBonusDef
	var shape := CorruptionShape.new()
	spark.add_to(shape, Element.Kind.NONE)
	var rewards := CorruptionRewards.new()
	var with_barrier := PlayerVitals.create(1000.0)
	with_barrier.set_maximums(1000.0, 500.0)
	with_barrier.take_damage(400.0)
	var without_barrier := PlayerVitals.create(1000.0)
	without_barrier.set_maximums(1000.0, 0.0)

	rewards.trigger(shape, 0.0)
	rewards.pay_out(with_barrier)
	rewards.trigger(shape, 10.0)
	rewards.pay_out(without_barrier)

	assert_almost_eq(with_barrier.barrier, 100.0 + 500.0 * spark.barrier_percent / 100.0, TOLERANCE)
	assert_eq(with_barrier.hp, 1000.0, "die Barriere heilt nicht")
	assert_eq(without_barrier.barrier, 0.0)
