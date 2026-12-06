extends ArenaCombatTestCase

# Regel 9 für Blink (neu, ohne TS-Vorlage; die Referenz: "Blink führt keine eigene Verringerung
# oder ein zweites Cap ein, das Cap liegt allein in character.config.ts"): Die Abklingzeit kommt
# aus `cooldown_reduction` der Endwerte, derselben Quelle wie beim Feuerball: Eine Verringerung
# verkürzt BEIDE Abklingzeiten. Die `BlinkConfig` hat keinen zweiten Wert dafür. Ein Wechsel der
# Ausrüstung bei offener Arena (`stats_changed`) gilt für den nächsten Blink.
#
# Erwartet wird von Hand gerechnet: Basis-Abklingzeit 5 s (Blink) und 0,5 s (Feuerball); mit 40 %
# Verringerung 3 s und 300 ms; die Warlock-Stiefel tragen den gewürfelten Grundwert
# Abklingzeitverringerung T2 mit Wurf 0 (`single_value`: 0,04 * 1,5 = +6 %): 4,7 s und 470 ms.
# Ein Frame mit `run_frame_with_aim(1.0)` lässt 1000 ms vergehen (der Deckel).

const AIM_LEFT: Vector2 = Vector2(100.0, 902.0)


## Wie viele Sekunden (zu 1000 ms) Blink nach dem Sprung noch braucht, aufgerundet auf Frames zu
## 10 ms: so genau misst es die Abklingzeit, ohne an einem Frame zu hängen.
func _seconds_until_blink_is_ready(arena: BossArena) -> float:
	var elapsed_ms := 0.0
	while not arena.get_blink().is_ready() and elapsed_ms < 10000.0:
		arena.run_frame_with_aim(0.01, AIM_LEFT)
		elapsed_ms += 10.0
	return elapsed_ms / 1000.0


func test_a_cooldown_reduction_of_40_percent_shortens_the_blink_cooldown() -> void:
	use_base_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.4})
	var arena := build_arena()
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(arena.get_blink().cooldown.get_remaining_ms(), 3000.0)
	assert_almost_eq(_seconds_until_blink_is_ready(arena), 3.0, 0.011)


func test_without_a_cooldown_reduction_the_blink_cooldown_is_the_base_cooldown() -> void:
	var arena := build_arena()
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(arena.get_blink().cooldown.get_remaining_ms(), 5000.0)


func test_equipment_that_adds_cooldown_reduction_shortens_the_blink_cooldown() -> void:
	# Warlock-Stiefel: +6 %: 5000 ms * 0,94 = 4700 ms.
	start_game_with_active_item("warlock_boots", single_value(&"cooldown_reduction", 2))
	var arena := build_arena()
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_almost_eq(arena.get_blink().cooldown.get_remaining_ms(), 4700.0, 0.001)


func test_one_cooldown_reduction_shortens_both_the_blink_and_the_fireball_cooldown() -> void:
	# Eine Quelle, zwei Fähigkeiten: 40 % machen aus 5 s 3 s (Blink) und aus 0,5 s 300 ms
	# (Feuerball).
	use_base_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.4})
	var arena := build_arena()
	Input.action_press(&"move_right")
	Input.action_press(&"fire")

	arena.try_blink()
	arena.run_frame_with_aim(0.0, AIM_LEFT)

	assert_eq(arena.get_blink().cooldown.get_remaining_ms(), 3000.0, "Blink")
	assert_eq(weapon_of(arena).get_cooldown().get_remaining_ms(), 300.0, "Feuerball")


func test_equipment_that_adds_cooldown_reduction_shortens_both_cooldowns() -> void:
	# +6 %: 5000 ms * 0,94 = 4700 ms (Blink) und 500 ms * 0,94 = 470 ms (Feuerball).
	start_game_with_active_item("warlock_boots", single_value(&"cooldown_reduction", 2))
	var arena := build_arena()
	Input.action_press(&"move_right")
	Input.action_press(&"fire")

	arena.try_blink()
	arena.run_frame_with_aim(0.0, AIM_LEFT)

	assert_almost_eq(arena.get_blink().cooldown.get_remaining_ms(), 4700.0, 0.001, "Blink")
	assert_almost_eq(weapon_of(arena).get_cooldown().get_remaining_ms(), 470.0, 0.001, "Feuerball")


func test_equipping_while_the_arena_is_open_changes_the_next_blink() -> void:
	start_game_with_stored_item("boots-1", "warlock_boots", single_value(&"cooldown_reduction", 2))
	var arena := build_arena()
	Input.action_press(&"move_left")
	arena.try_blink()
	assert_eq(arena.get_blink().cooldown.get_remaining_ms(), 5000.0, "noch im Lager")
	Input.action_release(&"move_left")
	wait_for_the_blink_cooldown(arena)

	var equip := GridMove.create(
		"boots-1", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(equip).is_ok)
	Input.action_press(&"move_right")
	arena.try_blink()

	assert_almost_eq(arena.get_blink().cooldown.get_remaining_ms(), 4700.0, 0.001)


func test_the_blink_config_has_no_value_for_the_cooldown_reduction() -> void:
	# Die Arena nimmt die Verringerung aus den Endwerten: Eine andere Config ändert sie nicht.
	use_base_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.4})
	var other := load("res://src/config/blink_config.tres").duplicate() as BlinkConfig
	other.distance = 100.0
	var arena := build_arena(true, other)
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(arena.get_blink().cooldown.get_remaining_ms(), 3000.0)
