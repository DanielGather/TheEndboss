extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.3, Etappe 11): Die Auslöser-Rune im Kampf. Erwartete
# Werte aus `rune_catalog.tres` (Sperrzeiten 1,5/1,2/1,0 s, Takt jeder 6./5./4. Wurf, Blink
# 2/3/4-mal, Schmerz 3/2,5/2 s). Etappe 12: Die Fähigkeitsleiste liest Sperrzeit, Zahl der
# Auslösungen und den gebundenen Zauber.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const INTERVAL_MS: float = 100.0

var _catalog: RuneCatalog


func before_all() -> void:
	_catalog = load(CATALOG_PATH) as RuneCatalog


func _state(rune_id: StringName, level: int = 1) -> TriggerRuneState:
	return TriggerRuneState.create(_catalog.get_trigger_rune(rune_id), level, INTERVAL_MS)


func test_twenty_crits_at_once_fire_once() -> void:
	var state := _state(&"trigger_crit")
	var fired := 0
	for _crit in 20:
		if state.try_fire(TriggerRuneDef.Kind.CRIT):
			fired += 1

	assert_eq(fired, 1)


func test_the_lockout_of_each_level_ends_exactly_on_time() -> void:
	for level: int in [1, 2, 3]:
		var state := _state(&"trigger_kill", level)
		var lockout := [1500.0, 1200.0, 1000.0][level - 1] as float
		assert_true(state.try_fire(TriggerRuneDef.Kind.KILL))
		state.advance(lockout - 1.0)
		assert_false(state.try_fire(TriggerRuneDef.Kind.KILL), "Stufe %d noch gesperrt" % level)
		state.advance(1.0)
		assert_true(state.try_fire(TriggerRuneDef.Kind.KILL), "Stufe %d wieder frei" % level)


func test_a_rune_fires_only_on_its_own_kind() -> void:
	var state := _state(&"trigger_pain")
	for kind: TriggerRuneDef.Kind in [TriggerRuneDef.Kind.CRIT, TriggerRuneDef.Kind.KILL]:
		assert_false(state.try_fire(kind))
	assert_false(state.count_cast())
	state.start_blink()
	assert_eq(state.advance(16.0), 0)
	assert_true(state.try_fire(TriggerRuneDef.Kind.PAIN))
	state.advance(2999.0)
	assert_false(state.try_fire(TriggerRuneDef.Kind.PAIN), "Schmerz Stufe 1: 3 s")


func test_the_cadence_fires_on_every_nth_cast() -> void:
	for level: int in [1, 2, 3]:
		var state := _state(&"trigger_cadence", level)
		var fired_on: Array[int] = []
		for cast in range(1, 13):
			if state.count_cast():
				fired_on.append(cast)
		var every := [6, 5, 4][level - 1] as int
		var expected: Array[int] = []
		for cast in range(every, 13, every):
			expected.append(cast)
		assert_eq(fired_on, expected, "Stufe %d" % level)


func test_a_blink_fires_n_times_one_after_another() -> void:
	for level: int in [1, 2, 3]:
		var state := _state(&"trigger_blink", level)
		state.start_blink()
		var fired := state.advance(16.0)
		assert_eq(fired, 1, "der erste sofort")
		for _step in 10:
			fired += state.advance(INTERVAL_MS)
		assert_eq(fired, level + 1, "Stufe %d: %d-mal" % [level, level + 1])


func test_a_new_blink_starts_the_row_again() -> void:
	var state := _state(&"trigger_blink")
	state.start_blink()
	assert_eq(state.advance(16.0), 1)
	state.start_blink()

	assert_eq(state.advance(16.0) + state.advance(INTERVAL_MS), 2)


# Etappe 12: Die Fähigkeitsleiste zeigt die Sperrzeit wie eine Abklingzeit (1 = eben gezündet, 0 =
# frei) und blitzt bei jeder Auslösung.
func test_the_lockout_shows_as_progress_and_remaining_time() -> void:
	var state := _state(&"trigger_crit", 2)
	assert_eq(state.get_lockout_progress(), 0.0, "frei")
	assert_eq(state.get_lockout_left_ms(), 0.0)

	state.try_fire(TriggerRuneDef.Kind.CRIT)
	assert_almost_eq(state.get_lockout_progress(), 1.0, 0.0001)
	state.advance(300.0)

	assert_almost_eq(state.get_lockout_left_ms(), 900.0, 0.0001, "Stufe 2: 1,2 s")
	assert_almost_eq(state.get_lockout_progress(), 0.75, 0.0001)


func test_every_kind_of_firing_counts() -> void:
	var crit := _state(&"trigger_crit")
	crit.try_fire(TriggerRuneDef.Kind.CRIT)
	crit.try_fire(TriggerRuneDef.Kind.CRIT)
	assert_eq(crit.get_fire_count(), 1, "gesperrt zählt nicht")
	var cadence := _state(&"trigger_cadence")
	for _cast in 12:
		cadence.count_cast()
	assert_eq(cadence.get_fire_count(), 2, "jeder 6. Wurf")
	var blink := _state(&"trigger_blink")
	blink.start_blink()
	for _step in 5:
		blink.advance(INTERVAL_MS)
	assert_eq(blink.get_fire_count(), 2, "zweimal hintereinander")


func test_the_state_knows_the_bound_spell_it_fires() -> void:
	var rune := _catalog.get_trigger_rune(&"trigger_kill")
	var state := TriggerRuneState.create(rune, 1, INTERVAL_MS, DungeonAbility.Id.RUNE_MINE)

	assert_eq(state.get_spell_id(), DungeonAbility.Id.RUNE_MINE)
	assert_eq(_state(&"trigger_kill").get_spell_id(), DungeonAbility.Id.FIREBALL, "ohne Angabe")
