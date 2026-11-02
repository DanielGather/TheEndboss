extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 10.3): Die aktiven Heilungsreduktionen der Figur. Gleiche Art
# stapelt sich nicht, ein neuer Treffer setzt die Dauer zurück, nach Ablauf ist es vorbei, und nur
# der erste Treffer eines Laufs verdient den Hinweis.

const TOLERANCE: float = 0.0001

var _ghostfire: HealingReductionDef
var _debuffs: PlayerDebuffs


func before_each() -> void:
	_ghostfire = load("res://src/config/dungeon/geisterbrand.tres") as HealingReductionDef
	_debuffs = PlayerDebuffs.new()


func _def(reduction: float, duration_sec: float = 5.0) -> HealingReductionDef:
	var def := HealingReductionDef.new()
	def.reduction = reduction
	def.duration_sec = duration_sec
	return def


func test_a_hit_starts_the_debuff_with_the_full_duration() -> void:
	_debuffs.apply(_ghostfire)

	var active := _debuffs.get_strongest()
	assert_true(_debuffs.has_active())
	assert_almost_eq(active.remaining_ms, 5000.0, TOLERANCE)
	assert_eq(_debuffs.get_active_reductions(), [0.5] as Array[float])


func test_another_hit_resets_the_duration_and_does_not_add_it() -> void:
	_debuffs.apply(_ghostfire)
	_debuffs.tick(3000.0)

	_debuffs.apply(_ghostfire)

	assert_almost_eq(_debuffs.get_strongest().remaining_ms, 5000.0, TOLERANCE)
	assert_eq(_debuffs.get_active_reductions().size(), 1, "keine zweite Reduktion")


func test_without_refresh_the_running_duration_goes_on() -> void:
	var no_refresh := _def(0.5)
	no_refresh.refresh_on_hit = false
	_debuffs.apply(no_refresh)
	_debuffs.tick(3000.0)

	_debuffs.apply(no_refresh)

	assert_almost_eq(_debuffs.get_strongest().remaining_ms, 2000.0, TOLERANCE)


func test_a_stronger_one_of_the_same_kind_replaces_the_weaker() -> void:
	_debuffs.apply(_def(0.3))

	_debuffs.apply(_def(0.6))

	assert_eq(_debuffs.get_active_reductions(), [0.6] as Array[float])


func test_a_weaker_one_of_the_same_kind_does_not_replace_the_stronger() -> void:
	_debuffs.apply(_def(0.6))

	_debuffs.apply(_def(0.3))

	assert_eq(_debuffs.get_active_reductions(), [0.6] as Array[float])


func test_the_debuff_runs_out_after_its_duration() -> void:
	_debuffs.apply(_ghostfire)

	_debuffs.tick(4999.0)
	assert_true(_debuffs.has_active())
	_debuffs.tick(2.0)

	assert_false(_debuffs.has_active())


func test_only_the_first_hit_of_a_run_asks_for_the_hint() -> void:
	assert_true(_debuffs.apply(_ghostfire))
	assert_false(_debuffs.apply(_ghostfire))
	_debuffs.tick(10000.0)
	assert_false(_debuffs.apply(_ghostfire), "auch nicht nach Ablauf")


func test_a_definition_without_a_hint_never_asks() -> void:
	var quiet := _def(0.5)
	quiet.show_first_hit_hint = false

	assert_false(_debuffs.apply(quiet))


func test_the_remaining_fraction_goes_down_with_time() -> void:
	_debuffs.apply(_ghostfire)
	_debuffs.tick(2500.0)

	assert_almost_eq(_debuffs.get_strongest().get_remaining_fraction(), 0.5, TOLERANCE)
