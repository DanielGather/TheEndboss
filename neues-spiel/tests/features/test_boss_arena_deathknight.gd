extends ArenaEncounterTestCase

# Neu, ohne Vorbild in TheIdle: die Arena gegen den Deathknight, den zweiten Boss (eine geerbte
# Szene der Boss-Arena mit anderem Boss und anderem Kampf). Die Spielfigur bleibt dieselbe: derselbe
# Feuerball, derselbe Blink, dieselben Werte. Der Boss ist ein Kreis, der der Figur nachläuft,
# Kontaktschaden macht und Feuerbälle aufnimmt. Das Ergebnis wird unter "deathknight" gebucht; er
# hat seit PRD Boss2 Etappe 7 eine Beutetabelle wie der Warlock (zwei Teile zur Wahl).
#
# Zahlen der ersten Version (`DeathknightFixture.keep_first_values`; der echte Kampf ist seit PRD
# Boss2 Etappe 6 stärker): Boss bei (900, 506,5) mit Radius 60 und 100 Leben, Figur bei (900, 893)
# mit Hitbox-Radius
# 18 (Abstand 386,5, weit außerhalb der Berührung), Basis-Angriffsschaden 1 (Seed 14, kein Krit),
# Kontaktschaden 10, Schild 50 (nimmt den Schaden vor dem Leben auf; das Schild selbst:
# test_deathknight_boss_shield.gd).

const DeathknightArenaScene = preload("res://src/features/boss_arena/deathknight_arena.tscn")
const DEATHKNIGHT: String = "deathknight"
const BOSS_CENTER: Vector2 = Vector2(900.0, 506.5)


func _build_deathknight_arena() -> BossArena:
	fake_cursor = FakeCursorAdapter.new()
	var arena := DeathknightArenaScene.instantiate() as BossArena
	arena.is_debug_build = true
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	weapon_of(arena).rng = seeded(14)
	var boss := arena.get_boss() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	boss.config = config
	boss.begin(arena.arena_config.get_boss_start_position())
	return arena


func _deathknight_of(arena: BossArena) -> DeathknightBoss:
	return arena.get_boss() as DeathknightBoss


## Der Boss verliert Schild und Leben (der Kampf ist am Ende des nächsten Frames gewonnen).
func _defeat_the_deathknight(arena: BossArena) -> void:
	arena.get_boss().take_damage(1000.0)


func _record() -> BossRecord:
	return GameState.save_data.boss_records[DEATHKNIGHT]


# Der Boss in der Arena


func test_the_arena_has_the_deathknight_in_its_middle() -> void:
	var arena := _build_deathknight_arena()

	assert_not_null(_deathknight_of(arena), "der Boss ist ein Deathknight")
	assert_eq(arena.get_boss().get_hitbox().center, BOSS_CENTER)
	assert_eq(arena.get_boss().get_hitbox().radius, 60.0)
	assert_eq(arena.get_boss().get_hp_fraction(), 1.0)


func test_the_arena_has_no_practice_target_with_the_boss() -> void:
	var arena := _build_deathknight_arena()

	assert_null(arena.get_practice_target())
	assert_null(arena.get_practice_readout())


func test_the_fight_is_against_the_deathknight() -> void:
	var arena := _build_deathknight_arena()

	assert_eq(arena.encounter_config.boss_id, DEATHKNIGHT)
	assert_eq(arena.encounter_config.display_name, "Deathknight")


func test_the_player_has_the_same_abilities_as_against_the_warlock() -> void:
	var warlock_arena := build_arena_with_boss()
	var deathknight_arena := _build_deathknight_arena()

	assert_eq(deathknight_arena.get_blink().cooldown.is_ready(), true)
	assert_eq(
		deathknight_arena.get_player_vitals().max_hp, warlock_arena.get_player_vitals().max_hp
	)
	assert_eq(
		deathknight_arena.blink_config.distance,
		warlock_arena.blink_config.distance,
		"dieselbe Blink-Config"
	)
	assert_eq(
		weapon_of(deathknight_arena).fireball_config,
		weapon_of(warlock_arena).fireball_config,
		"dieselbe Feuerball-Config"
	)
	assert_not_null(deathknight_arena.get_node("%AbilityBar"), "dieselbe Fähigkeitenleiste")


# Der Boss läuft der Figur nach (PRD Boss2 3.1)


func test_the_boss_walks_to_the_standing_player_and_touching_hurts() -> void:
	var arena := _build_deathknight_arena()
	var vitals := arena.get_player_vitals()

	run_frames(arena, 600, AIM)

	assert_ne(arena.get_boss().get_hitbox().center, BOSS_CENTER)
	assert_lt(vitals.hp, vitals.max_hp, "Kontaktschaden der Arena")


# Feuerball und Kontakt


func test_a_fireball_hit_takes_the_attack_damage_from_the_shield_first() -> void:
	var arena := _build_deathknight_arena()

	hit_the_boss_once(arena)

	assert_eq(arena.get_damage_dealt(), 1.0)
	assert_eq(_deathknight_of(arena).get_shield_fraction(), 0.98, "49 von 50")
	assert_eq(arena.get_boss().get_hp_fraction(), 1.0, "das Leben bleibt unberührt")


func test_with_a_broken_shield_a_hit_lowers_the_life() -> void:
	var arena := _build_deathknight_arena()
	arena.get_boss().take_damage(50.0)

	hit_the_boss_once(arena)

	assert_eq(_deathknight_of(arena).get_shield_fraction(), 0.0)
	assert_eq(arena.get_boss().get_hp_fraction(), 0.99)


func test_a_missed_fireball_heals_the_boss_by_two_percent() -> void:
	var arena := _build_deathknight_arena()
	arena.get_boss().take_damage(100.0)

	# Zielpunkt links oben außerhalb des Kreises: Der Feuerball verlässt die Arena.
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(20.0, 20.0))
	Input.action_release(&"fire")
	run_frames(arena, 150, Vector2(20.0, 20.0))

	assert_eq(arena.get_boss().get_hp_fraction(), 0.52)


func test_the_boss_hurts_the_figure_on_contact_with_the_contact_damage() -> void:
	var arena := _build_deathknight_arena()
	var vitals := arena.get_player_vitals()
	var life_before := vitals.hp
	player_of(arena).position = BOSS_CENTER

	run_frames(arena, 1, AIM)

	assert_eq(vitals.hp, life_before - 10.0)


func test_the_arena_signals_the_victory_when_the_boss_is_defeated() -> void:
	var arena := _build_deathknight_arena()
	watch_signals(arena)

	_defeat_the_deathknight(arena)

	assert_signal_emit_count(arena, "boss_defeated", 1)


# Ergebnis


func test_a_victory_books_an_attempt_and_a_win_for_the_deathknight_only() -> void:
	var arena := _build_deathknight_arena()
	_defeat_the_deathknight(arena)

	run_frames(arena, 80, AIM)

	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RESULT)
	assert_eq(_record().attempts, 1)
	assert_eq(_record().wins, 1)
	assert_false(GameState.save_data.boss_records.has(WARLOCK), "der Warlock bleibt unberührt")


func test_a_defeat_books_an_attempt_without_a_win() -> void:
	var arena := _build_deathknight_arena()

	lose_and_wait(arena)

	assert_eq(_record().attempts, 1)
	assert_eq(_record().wins, 0)


func test_the_victory_text_names_the_deathknight() -> void:
	var arena := _build_deathknight_arena()
	_defeat_the_deathknight(arena)

	run_frames(arena, 80, AIM)

	assert_eq(
		(result_screen_of(arena).get_node("%MessageLabel") as Label).text,
		"Deathknight ist besiegt."
	)


func test_after_the_victory_two_deathknight_items_are_offered() -> void:
	# PRD Boss2 4 (Etappe 7): Beutetabelle wie beim Warlock, zwei Teile zur Wahl.
	var arena := _build_deathknight_arena()
	_defeat_the_deathknight(arena)

	run_frames(arena, 80, AIM)

	var offer := result_screen_of(arena).get_offer()
	assert_not_null(offer)
	assert_eq(offer.offered_item_ids.size(), 2)
	for item_id in offer.offered_item_ids:
		assert_true(item_id.begins_with("deathknight_"), item_id)
	assert_true((result_screen_of(arena).get_node("%LootChoice") as Control).visible)


func test_the_knight_dies_with_the_victory() -> void:
	var arena := _build_deathknight_arena()
	_defeat_the_deathknight(arena)

	assert_eq(_deathknight_of(arena).get_body().get_animation_name(), DeathknightLook.CLIP_DEATH)


## Der Deathknight in der Wut (Schild weg, 25 % Leben), und die Fessel mit `chain_count` Ketten
## hält die Figur (Wunsch von Daniel vom 21.11.2026).
func _held_arena(chain_count: int) -> BossArena:
	var arena := _build_deathknight_arena()
	var boss := _deathknight_of(arena)
	boss.config.death_grip = boss.config.death_grip.duplicate() as DeathGripConfig
	boss.config.death_grip.root_min_chains = chain_count
	boss.config.death_grip.root_max_chains = chain_count
	boss.begin(BOSS_CENTER)
	boss.take_damage(125.0)
	var player := player_of(arena).get_hitbox()
	boss.advance(3000.0, player, ARENA_SIZE)
	boss.advance(800.0, player, ARENA_SIZE)
	return arena


func test_a_blink_in_the_fetters_tears_one_chain_and_the_others_hold() -> void:
	var arena := _held_arena(3)
	Input.action_press(&"move_right")

	arena.try_blink()
	arena.try_blink()

	assert_eq(player_of(arena).position, PLAYER_START, "die übrigen Ketten halten sie")
	assert_eq(
		arena.get_boss().get_targets().size(), 3, "Boss und zwei Glieder; der zweite Blink lädt"
	)


func test_a_blink_with_the_last_chain_frees_the_player() -> void:
	var arena := _held_arena(2)
	var boss := arena.get_boss()
	boss.take_damage_on(boss.get_targets()[1].target_id, INF)
	Input.action_press(&"move_right")

	arena.try_blink()

	assert_eq(player_of(arena).position, PLAYER_START + Vector2(250.0, 0.0))
