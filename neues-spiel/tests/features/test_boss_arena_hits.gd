extends ArenaCombatTestCase

# Portiert aus `applyDamageToBoss`, `showDamageNumber` und `update` in BossGame.ts (TheIdle), mit
# dem Übungsziel statt des Bosses (Debug-Hilfe der Phase 7b): Ein Treffer geht ans Ziel (Schaden,
# Krit), eine Schadenszahl erscheint an der Einschlagstelle, die Summe des verursachten Schadens
# zählt (`damageDealt`: dieselbe Zahl für den Lebensraub und später für `account_stats`), ein
# Fehlschuss wird gezählt. Das Übungsziel gibt es nur im Debug-Build. Die Referenz hat dazu keinen
# Test, alle Tests sind neu. Der Schaden der Basis-Charakterwerte: 1 (kein Krit mit Seed 14);
# Regel 9 für alle Charakterwerte: test_boss_arena_stats.gd.
#
# Der Weg zum Ziel: Von der Stabspitze (972, 902) zum Ziel (900, 300) sind rund 606 Einheiten, bei
# 700 pro Sekunde rund 0,87 s oder 54 Frames; ein Treffer meldet sich nach spätestens 80 Frames.

const TARGET_POINT: Vector2 = Vector2(900.0, 300.0)


func _fire_at_the_target(arena: BossArena) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)
	Input.action_release(&"fire")
	run_until_resolved(arena, TARGET_POINT)


# Das Übungsziel


func test_the_practice_target_exists_in_a_debug_build() -> void:
	var arena := build_arena(true)

	assert_not_null(target_of(arena))
	assert_eq(target_of(arena).position, Vector2(900.0, 300.0))


func test_there_is_no_practice_target_in_a_release_build() -> void:
	var arena := build_arena(false)

	assert_null(target_of(arena))


func test_a_release_build_lets_the_fireballs_fly_without_hitting_anything() -> void:
	var arena := build_arena(false)
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)
	Input.action_release(&"fire")

	run_frames(arena, 120, TARGET_POINT)

	assert_eq(weapon_of(arena).get_projectiles().size(), 0, "durch das Ziel geflogen und verlassen")
	assert_eq(arena.get_damage_dealt(), 0.0)


# Treffer


func test_a_fireball_aimed_at_the_target_hits_it() -> void:
	var arena := build_arena()

	_fire_at_the_target(arena)

	assert_eq(target_of(arena).state.hit_count, 1)
	assert_eq(target_of(arena).state.miss_count, 0)


func test_the_hit_deals_the_attack_damage_of_the_character() -> void:
	# Basis-Angriffsschaden 1 (`character_config.tres`), Seed 14: erster Wurf 0,9965, kein Krit.
	var arena := build_arena()

	_fire_at_the_target(arena)

	assert_eq(target_of(arena).state.last_damage, 1.0)
	assert_false(target_of(arena).state.last_was_crit)
	assert_eq(target_of(arena).state.hp, 99.0)


func test_a_crit_roll_shows_as_a_crit_with_the_crit_damage() -> void:
	# Seed 28: erster Wurf 0,0386 < 5 % Basis-Krit-Chance: Krit, Schaden mal 2 (Basis-Krit-Schaden).
	var arena := build_arena()
	weapon_of(arena).rng = seeded(28)

	_fire_at_the_target(arena)

	assert_true(target_of(arena).state.last_was_crit)
	assert_eq(target_of(arena).state.last_damage, 2.0)
	assert_eq(target_of(arena).state.crit_count, 1)


func test_the_damage_dealt_adds_up_every_hit() -> void:
	var arena := build_arena()
	assert_eq(arena.get_damage_dealt(), 0.0)

	_fire_at_the_target(arena)

	assert_eq(arena.get_damage_dealt(), 1.0)


func test_the_damage_dealt_is_the_number_of_the_target_state() -> void:
	# Eine Zahl für Lebensraub, Zähler und Anzeige: die Summe des verursachten Schadens.
	var arena := build_arena()
	weapon_of(arena).rng = seeded(28)

	_fire_at_the_target(arena)

	assert_eq(arena.get_damage_dealt(), target_of(arena).state.total_damage)


# Schadenszahlen


func test_a_hit_shows_a_damage_number_at_the_impact() -> void:
	var arena := build_arena()

	_fire_at_the_target(arena)

	var numbers := numbers_of(arena).get_children()
	assert_eq(numbers.size(), 1)
	var number := numbers[0] as DamageNumber
	assert_not_null(number)
	# 30 über der Einschlagstelle, die auf der Kante des Zielkreises (Abstand 82,5 unter der Mitte)
	# oder davor liegt.
	assert_lt(number.position.y, 300.0 + 82.5)
	assert_almost_eq(number.position.x, 900.0, 25.0)


func test_a_crit_shows_a_crit_number() -> void:
	var arena := build_arena()
	weapon_of(arena).rng = seeded(28)

	_fire_at_the_target(arena)

	var number := numbers_of(arena).get_child(0) as DamageNumber
	var label := number.get_node("%Label") as Label
	assert_eq(label.text, "2,00")
	assert_eq(label.get_theme_font_size(&"font_size"), 56)


# Fehlschüsse


func test_a_fireball_that_leaves_the_arena_counts_as_a_miss() -> void:
	# Nach links, weit am Ziel vorbei: Nach rund 1,43 s hat er die Arena (mit Rand 30) verlassen.
	var arena := build_arena()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_until_resolved(arena, Vector2(100.0, 902.0))

	assert_eq(target_of(arena).state.miss_count, 1)
	assert_eq(target_of(arena).state.hit_count, 0)
	assert_eq(arena.get_damage_dealt(), 0.0)
