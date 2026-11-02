extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 10.3 und 17.19): Geisterbrand. Jede Heilung außer einer Belohnung
# ist um die stärkste aktive Reduktion gemindert; gleiche Art stapelt sich nicht, ein neuer Treffer
# setzt die Dauer zurück, nach Ablauf heilt es wieder voll, die Phönix-Wiederbelebung beendet es.

const TOLERANCE: float = 0.0001

var _ghostfire: HealingReductionDef
var _debuffs: PlayerDebuffs
var _vitals: PlayerVitals


func before_each() -> void:
	_ghostfire = load("res://src/config/dungeon/geisterbrand.tres") as HealingReductionDef
	_debuffs = PlayerDebuffs.new()
	_vitals = PlayerVitals.create(100.0)
	_vitals.hp = 10.0


func _def(reduction: float, duration_sec: float = 5.0) -> HealingReductionDef:
	var def := HealingReductionDef.new()
	def.reduction = reduction
	def.duration_sec = duration_sec
	return def


# HealingCalc


func test_the_strongest_reduction_applies() -> void:
	var reductions: Array[float] = [0.2, 0.5, 0.3]

	assert_almost_eq(HealingCalc.apply(10.0, reductions), 5.0, TOLERANCE)


func test_without_a_reduction_the_heal_is_unchanged() -> void:
	assert_eq(HealingCalc.apply(10.0, [] as Array[float]), 10.0)


func test_two_reductions_of_fifty_percent_do_not_add_up_to_zero_heal() -> void:
	var reductions: Array[float] = [0.5, 0.5]

	assert_almost_eq(HealingCalc.apply(10.0, reductions), 5.0, TOLERANCE)


func test_a_full_reduction_leaves_nothing_but_never_negative() -> void:
	var reductions: Array[float] = [1.0, 1.5]

	assert_eq(HealingCalc.apply(10.0, reductions), 0.0)
	assert_eq(HealingCalc.apply(-4.0, [] as Array[float]), 0.0)


# Auf die Heilung der Figur


func test_regeneration_lifesteal_and_upgrades_heal_half_under_ghostfire() -> void:
	_vitals.debuffs.apply(_ghostfire)

	assert_almost_eq(_vitals.heal(10.0, PlayerVitals.SOURCE_REGEN), 5.0, TOLERANCE)
	assert_almost_eq(_vitals.heal(10.0, PlayerVitals.SOURCE_LIFESTEAL), 5.0, TOLERANCE)
	assert_almost_eq(_vitals.heal(10.0, PlayerVitals.SOURCE_UPGRADE), 5.0, TOLERANCE)


func test_a_reward_heal_is_not_reduced() -> void:
	_vitals.debuffs.apply(_ghostfire)

	assert_almost_eq(_vitals.heal(10.0, PlayerVitals.SOURCE_REWARD), 10.0, TOLERANCE)


func test_after_the_time_the_heal_is_full_again() -> void:
	_vitals.debuffs.apply(_ghostfire)
	_vitals.tick(5001.0)

	assert_almost_eq(_vitals.heal(10.0, PlayerVitals.SOURCE_REGEN), 10.0, TOLERANCE)


func test_the_revival_of_the_phoenix_ends_the_debuff() -> void:
	_vitals.debuffs.apply(_ghostfire)
	_vitals.hp = 0.0

	_vitals.revive(0.5)

	assert_false(_vitals.debuffs.has_active())


func test_the_real_ghostfire_is_valid_with_the_values_of_the_prd() -> void:
	assert_eq(_ghostfire.validate(), [] as Array[String])
	assert_eq(_ghostfire.reduction, 0.5)
	assert_eq(_ghostfire.duration_sec, 5.0)
	assert_true(_ghostfire.refresh_on_hit)
	assert_eq(_ghostfire.stack_id, &"healing_reduction")
	assert_eq(_ghostfire.describe_hint(), "Geisterbrand: Heilung −50 %")
	assert_string_contains(_ghostfire.describe(), "5 s")
	assert_string_contains(_ghostfire.describe(), "50 %")


func test_invalid_values_are_rejected() -> void:
	var bad := _def(1.5, 0.0)
	bad.description = "ohne Platzhalter"
	bad.stack_id = &""

	var problems := " ".join(bad.validate())

	assert_string_contains(problems, "reduction")
	assert_string_contains(problems, "duration_sec")
	assert_string_contains(problems, "stack_id")
	assert_string_contains(problems, "description")


func test_the_magician_of_the_content_applies_ghostfire_with_its_beam() -> void:
	var mage := load("res://src/config/dungeon/enemies/cultist_mage.tres") as MageEnemyDef

	assert_not_null(mage.on_hit_debuff)
	assert_eq(mage.on_hit_debuff.display_name, "Geisterbrand")
