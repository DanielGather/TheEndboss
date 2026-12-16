extends ArenaCombatTestCase

# Portiert aus `BossGame.update`, `updateContactDamage` und `applyDamageToPlayer` (BossGame.ts,
# TheIdle): Der Schaden von Arkankugel, Feuerwand und Strahlenkreuz kommt aus dem Frame des Boss und
# geht auf das Leben der Spielfigur (ohne Prüfung auf Unverwundbarkeit, wie in der Referenz), der
# Kontaktschaden trifft nur eine verwundbare Figur (10 Schaden, danach 1 s unverwundbar), die Leiste
# über der Figur zeigt ihr Leben. Der Tod der Figur und das Ergebnis kommen mit 7d. Die Referenz hat
# dazu keinen Test, alle Tests sind neu. Zahlen: Leben der Figur 100 (Basis), Schaden der Kugel 15,
# der Wand 40, der Strahlen 20, Kontaktschaden 10; die Figur steht bei (900, 893) mit Radius 18, der
# Boss bei (900, 506,5) mit Radius 55 (Berührung bis Abstand 73).  Kontakt in der Referenz: Der
# Mover schiebt den Boss aus der Figur hinaus auf genau den Mindestabstand (73), und die Berührung
# zählt bis einschließlich dieses Abstands. Positionen mit exakter Rechnung (die Figur 40 unter dem
# Boss, er wird auf y = 473,5 geschoben) machen den Test deterministisch.

const CONTACT_POINT: Vector2 = Vector2(900.0, 546.5)


func _hp_of(arena: BossArena) -> float:
	return arena.get_player_vitals().hp


func _bar_of(arena: BossArena) -> EntityHealthBar:
	return arena.get_node("%PlayerHealthBar") as EntityHealthBar


## Frames, bis das Leben der Figur sinkt (höchstens `limit`); gibt zurück, ob es gesunken ist.
func _run_until_the_player_is_hurt(arena: BossArena, limit: int = 250) -> bool:
	var hp_before := _hp_of(arena)
	for frame in limit:
		arena.run_frame_with_aim(FRAME_S, Vector2(900.0, 300.0))
		if _hp_of(arena) < hp_before:
			return true
	return false


## Die Figur steht 40 unter dem Boss, ein Frame schiebt den Boss auf den Mindestabstand und es kommt
## zur Berührung.
func _touch_the_boss(arena: BossArena) -> void:
	player_of(arena).place_at(CONTACT_POINT)
	arena.run_frame_with_aim(FRAME_S, Vector2(900.0, 300.0))


# --- Arkankugel ---


## Ein Boss, der still steht und jede Sekunde eine Arkankugel schießt (Schaden 15, 380 pro Sekunde).
func _orb_gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	gameplay.arcane_orb.damage = 15.0
	return gameplay


func test_an_orb_that_hits_the_player_takes_fifteen_life() -> void:
	var arena := build_arena_with_boss(_orb_gameplay())

	assert_true(_run_until_the_player_is_hurt(arena))

	assert_eq(_hp_of(arena), 85.0)


func test_the_damage_of_an_orb_comes_from_the_config() -> void:
	var gameplay := _orb_gameplay()
	gameplay.arcane_orb.damage = 12.0
	var arena := build_arena_with_boss(gameplay)

	assert_true(_run_until_the_player_is_hurt(arena))

	assert_eq(_hp_of(arena), 88.0)


func test_an_orb_hits_even_an_invulnerable_player() -> void:
	# Die Unverwundbarkeit (Blink, Kontakt) gilt nur gegen den Kontaktschaden, nicht gegen die
	# Angriffe.
	var arena := build_arena_with_boss(_orb_gameplay())
	arena.get_player_vitals().grant_invulnerability(100000.0)

	assert_true(_run_until_the_player_is_hurt(arena))

	assert_eq(_hp_of(arena), 85.0)


func test_the_life_signal_reports_the_hit() -> void:
	var arena := build_arena_with_boss(_orb_gameplay())
	watch_signals(arena)

	_run_until_the_player_is_hurt(arena)

	assert_signal_emitted_with_parameters(arena, "player_hp_changed", [85.0, 100.0])


func test_a_quiet_frame_does_not_report_any_life() -> void:
	var arena := build_arena_with_boss()
	watch_signals(arena)

	run_frames(arena, 5, Vector2(900.0, 300.0))

	assert_signal_not_emitted(arena, "player_hp_changed")


# --- Feuerwand ---


func test_a_wall_that_reaches_the_player_takes_thirty_life() -> void:
	# Vorwarnung 1,2 s, dann fährt die Wand 700 pro Sekunde bis zur Figur bei x = 900: höchstens
	# 1 + 1,2 + 1,3 s, also unter 4 s (250 Frames zu 16 ms).
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.min_phase = 1
	gameplay.sweep_wall.cooldown_s = 1.0
	var arena := build_arena_with_boss(gameplay)

	assert_true(_run_until_the_player_is_hurt(arena, 300))

	assert_eq(_hp_of(arena), 70.0)


# --- Strahlenkreuz ---


func test_a_beam_that_reaches_the_player_takes_twenty_five_life() -> void:
	# Der Warlock springt in die Mitte, die Figur steht 387 unter ihm: Die Strahlen (Startwinkel 0,
	# im Uhrzeigersinn) erreichen sie nach einigen Sekunden.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.min_phase = 1
	gameplay.rotating_beams.cooldown_s = 1.0
	gameplay.rotating_beams.randomize_start_angle = false
	gameplay.rotating_beams.random_direction = false
	var arena := build_arena_with_boss(gameplay)

	assert_true(_run_until_the_player_is_hurt(arena, 1000))

	assert_eq(_hp_of(arena), 75.0)


# --- Kontakt ---


func test_touching_the_boss_costs_ten_life() -> void:
	var arena := build_arena_with_boss()

	_touch_the_boss(arena)

	assert_eq(_hp_of(arena), 90.0)


func test_the_contact_makes_the_player_invulnerable_for_one_second() -> void:
	var arena := build_arena_with_boss()

	_touch_the_boss(arena)

	assert_true(arena.get_player_vitals().is_invulnerable())
	# Die Unverwundbarkeit wird nach dem Tick des Frames gesetzt: Es stehen die vollen 1000 ms an.
	assert_eq(arena.get_player_vitals().get_invulnerability_remaining_ms(), 1000.0)


func test_a_player_who_stays_in_contact_is_hit_again_after_the_invulnerability() -> void:
	# 1000 ms Unverwundbarkeit, ein Frame hat 16 ms: Nach 62 weiteren Frames sind noch 8 ms übrig,
	# nach dem 63. ist sie vorbei, und im selben Frame trifft der Kontakt wieder.
	var arena := build_arena_with_boss()
	_touch_the_boss(arena)

	run_frames(arena, 62, Vector2(900.0, 300.0))
	assert_eq(_hp_of(arena), 90.0, "noch unverwundbar")

	run_frames(arena, 1, Vector2(900.0, 300.0))
	assert_eq(_hp_of(arena), 80.0)


func test_contact_damage_does_not_hit_an_invulnerable_player() -> void:
	var arena := build_arena_with_boss()
	arena.get_player_vitals().grant_invulnerability(500.0)

	_touch_the_boss(arena)

	assert_eq(_hp_of(arena), 100.0)


func test_a_player_who_is_far_from_the_boss_takes_no_contact_damage() -> void:
	var arena := build_arena_with_boss()

	run_frames(arena, 30, Vector2(900.0, 300.0))

	assert_eq(_hp_of(arena), 100.0)


func test_a_defeated_boss_does_no_contact_damage() -> void:
	var arena := build_arena_with_boss()
	arena.get_boss().take_damage(100.0)

	_touch_the_boss(arena)

	assert_eq(_hp_of(arena), 100.0)


func test_the_contact_damage_and_time_come_from_the_player_combat_config() -> void:
	var arena := build_arena_with_boss()
	var config := arena.player_combat_config.duplicate() as PlayerCombatConfig
	config.contact_damage = 25.0
	config.contact_invulnerability_s = 2.0
	arena.player_combat_config = config

	_touch_the_boss(arena)

	assert_eq(_hp_of(arena), 75.0)
	assert_eq(arena.get_player_vitals().get_invulnerability_remaining_ms(), 2000.0)


# --- Leiste über der Figur ---


func test_the_player_bar_sits_on_the_player_and_is_full_at_the_start() -> void:
	var arena := build_arena_with_boss()

	assert_eq(_bar_of(arena).position, PLAYER_START)
	assert_eq(_bar_of(arena).get_fraction(), 1.0)


func test_the_player_bar_follows_the_player() -> void:
	var arena := build_arena_with_boss()
	Input.action_press(&"move_left")

	run_frames(arena, 10, Vector2(900.0, 300.0))

	assert_eq(_bar_of(arena).position, player_of(arena).position)
	assert_lt(_bar_of(arena).position.x, PLAYER_START.x)


func test_the_player_bar_shows_the_life_after_damage() -> void:
	var arena := build_arena_with_boss()

	_touch_the_boss(arena)

	assert_almost_eq(_bar_of(arena).get_fraction(), 0.9, 0.0001)


func test_the_player_bar_takes_its_size_from_the_player_config() -> void:
	# Im Boss-Kampf die dickere Leiste mit Zahl (`boss_fight_health_bar`): Breite 90, Höhe 16,
	# Abstand 54. Der Dungeon behält die dezente Leiste der Referenz (50, 6, 50).
	var bar_rect := _bar_of(build_arena_with_boss()).get_bar_rect()

	assert_eq(bar_rect.size, Vector2(90.0, 16.0))
	assert_eq(bar_rect.position, Vector2(-45.0, -54.0))


func test_the_player_bar_shows_the_life_as_a_number() -> void:
	var arena := build_arena_with_boss()

	_touch_the_boss(arena)

	assert_eq(_bar_of(arena).get_value_text(), "90 / 100")
	assert_true(_bar_of(arena).has_value())


func test_there_is_a_player_bar_without_a_boss_too() -> void:
	var arena := build_arena()

	assert_eq(_bar_of(arena).get_fraction(), 1.0)
