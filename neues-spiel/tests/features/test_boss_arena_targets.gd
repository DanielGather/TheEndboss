extends ArenaCombatTestCase

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitt 6): Die Arena fragt den Boss nach allen
# Zielen, Kontaktkreisen, der Bewegungsgrenze der Figur, der Heilung bei Fehlschuss und dem
# Heilfaktor, und sie gibt ihm vor `begin` das Profil der Spielfigur. Der Test-Boss
# (`FakeMultiTargetBoss`) antwortet mit den Werten des Tests.
#
# Zahlen: Figur bei (900, 893), Hitbox-Radius 18, Stabspitze (972, 902), Tempo 400, Blink 250 weit,
# Grundschaden 1 (Seed 14 der Waffe: kein Krit). Der Schuss auf (900, 400) fliegt von der
# Stabspitze in Richtung (−72, −502); nach 40 % des Weges ist er bei (943,2; 701,2), dort steht das
# Add.

const BOSS_AIM: Vector2 = Vector2(900.0, 400.0)
const ADD_ID: int = 7
const LEFT_AIM: Vector2 = Vector2(100.0, 902.0)


func _build_arena_with_fake_boss() -> BossArena:
	var fake := FakeMultiTargetBoss.new()
	var scene := PackedScene.new()
	scene.pack(fake)
	fake.free()
	fake_cursor = FakeCursorAdapter.new()
	var arena := BossArenaScene.instantiate() as BossArena
	arena.boss_scene = scene
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	weapon_of(arena).rng = seeded(14)
	return arena


func _boss_of(arena: BossArena) -> FakeMultiTargetBoss:
	return arena.get_boss() as FakeMultiTargetBoss


func _target(target_id: int, center: Vector2, radius: float) -> CombatTarget:
	return CombatTarget.create(
		target_id, CircleHitbox.create(center, radius), CombatTarget.Kind.ADD
	)


## Der Boss bei (900, 400) und davor auf dem Weg das Add.
func _boss_with_add_in_front(arena: BossArena) -> void:
	_boss_of(arena).targets = [
		_target(BossCharacter.BOSS_TARGET_ID, Vector2(900.0, 400.0), 55.0),
		_target(ADD_ID, Vector2(943.0, 701.0), 30.0),
	]


## Ein Schuss auf diesen Punkt, danach Frames, bis etwas getroffen ist (höchstens `limit`).
func _shoot_once(arena: BossArena, aim_point: Vector2, limit: int = 120) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, aim_point)
	Input.action_release(&"fire")
	for frame in limit:
		arena.run_frame_with_aim(FRAME_S, aim_point)
		if not _boss_of(arena).damage_by_target.is_empty():
			return


func _vitals_of(arena: BossArena) -> PlayerVitals:
	return arena.get_player_vitals()


# --- Ziele ---


func test_the_fireball_hits_the_first_target_on_its_way_with_its_id() -> void:
	var arena := _build_arena_with_fake_boss()
	_boss_with_add_in_front(arena)

	_shoot_once(arena, BOSS_AIM)

	var damage_by_target := _boss_of(arena).damage_by_target
	assert_eq(damage_by_target.size(), 1)
	assert_eq(damage_by_target.get(ADD_ID), 1.0)
	assert_eq(arena.get_damage_dealt(), 1.0)
	assert_eq(numbers_of(arena).get_child_count(), 1)


func test_without_the_add_the_boss_is_hit() -> void:
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).targets = [_target(BossCharacter.BOSS_TARGET_ID, Vector2(900.0, 400.0), 55.0)]

	_shoot_once(arena, BOSS_AIM)

	var damage_by_target := _boss_of(arena).damage_by_target
	assert_eq(damage_by_target.size(), 1)
	assert_eq(damage_by_target.get(BossCharacter.BOSS_TARGET_ID), 1.0)


# --- Abwehr (Immun) ---


func test_a_deflected_hit_shows_the_text_and_counts_nothing() -> void:
	# Schaden 10 und 50 % Lebensraub: Abgewehrt gibt es weder Schaden noch Heilung.
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 10.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).targets = [_target(BossCharacter.BOSS_TARGET_ID, Vector2(900.0, 400.0), 55.0)]
	_boss_of(arena).deflection_text = "Immun"
	_vitals_of(arena).take_damage(50.0)

	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, BOSS_AIM)
	Input.action_release(&"fire")
	run_frames(arena, 80, BOSS_AIM)

	assert_eq(_boss_of(arena).deflected_ids, [BossCharacter.BOSS_TARGET_ID] as Array[int])
	assert_eq(_boss_of(arena).damage_by_target.size(), 0)
	assert_eq(arena.get_damage_dealt(), 0.0)
	assert_eq(_vitals_of(arena).hp, 50.0)
	assert_eq(numbers_of(arena).get_child_count(), 1, "der Text statt einer Zahl")


# --- Heilung bei Fehlschuss ---


func test_a_miss_heals_a_boss_that_heals_on_misses() -> void:
	var arena := _build_arena_with_fake_boss()

	_shoot_once(arena, LEFT_AIM)

	assert_eq(_boss_of(arena).miss_heals, 1)


func test_a_miss_does_not_heal_a_boss_that_does_not_heal_on_misses() -> void:
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).heals_on_miss = false

	_shoot_once(arena, LEFT_AIM)

	assert_eq(_boss_of(arena).miss_heals, 0)


# --- Bewegungsgrenze ---


func test_the_constraint_keeps_the_player_inside_the_circle() -> void:
	# Radius 70, Figur 18: Ihre Mitte bleibt 52 von der Mitte, statt 384 nach rechts zu laufen.
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).constraint = PlayerConstraint.create(PLAYER_START, 70.0)
	Input.action_press(&"move_right")

	run_frames(arena, 60, LEFT_AIM)

	var center := player_of(arena).get_hitbox().center
	assert_almost_eq(center.x, PLAYER_START.x + 52.0, 0.001)
	assert_almost_eq(center.y, PLAYER_START.y, 0.001)


func test_blink_is_not_held_by_the_constraint() -> void:
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).constraint = PlayerConstraint.create(PLAYER_START, 70.0)
	Input.action_press(&"move_right")

	arena.try_blink()
	run_frames(arena, 5, LEFT_AIM)

	assert_gt(player_of(arena).position.x, PLAYER_START.x + 250.0)


func test_a_caged_player_fires_from_inside_the_cage_and_hits_its_wall() -> void:
	# Der Käfig (Radius 70) liegt 52 links der Figur, sie steht an seinem Rand. Die Stabspitze
	# (972, 902) liegt 124 von seiner Mitte, also draußen; der Feuerball startet auf der Wand.
	var arena := _build_arena_with_fake_boss()
	var cage_center := PLAYER_START - Vector2(52.0, 0.0)
	_boss_of(arena).constraint = PlayerConstraint.create(cage_center, 70.0)
	_boss_of(arena).targets = [
		CombatTarget.create(9, CircleHitbox.create(cage_center, 70.0), CombatTarget.Kind.CAGE)
	]

	_shoot_once(arena, Vector2(1700.0, 902.0))

	assert_eq(_boss_of(arena).damage_by_target.get(9), 1.0)


func test_a_player_outside_the_constraint_fires_from_the_staff() -> void:
	# Hinausgeblinkt: Der Kreis hält den Start des Feuerballs nicht mehr fest.
	var arena := _build_arena_with_fake_boss()
	var far_center := PLAYER_START - Vector2(400.0, 0.0)
	_boss_of(arena).constraint = PlayerConstraint.create(far_center, 70.0)
	_boss_of(arena).targets = [_target(4, Vector2(1100.0, 902.0), 20.0)]

	_shoot_once(arena, Vector2(1700.0, 902.0))

	assert_eq(_boss_of(arena).damage_by_target.get(4), 1.0)


# --- Kontakt ---


func test_every_contact_circle_hurts_but_only_once_per_frame() -> void:
	# Der Boss selbst ist weit weg; zwei Kontaktkreise liegen auf der Figur: 10 Schaden, nicht 20.
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).contact_hitboxes = [
		CircleHitbox.create(Vector2(100.0, 100.0), 30.0),
		CircleHitbox.create(PLAYER_START, 20.0),
		CircleHitbox.create(PLAYER_START + Vector2(10.0, 0.0), 20.0),
	]

	arena.run_frame_with_aim(FRAME_S, LEFT_AIM)

	assert_eq(_vitals_of(arena).hp, 90.0)


func test_no_contact_circle_no_contact_damage() -> void:
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).contact_hitboxes = []
	_boss_of(arena).hitbox = CircleHitbox.create(PLAYER_START, 55.0)

	arena.run_frame_with_aim(FRAME_S, LEFT_AIM)

	assert_eq(_vitals_of(arena).hp, 100.0)


# --- Heilfaktor ---


func test_the_healing_multiplier_scales_the_regeneration() -> void:
	# 10 Leben pro Sekunde, eine Sekunde, Faktor 0,5: +5.
	use_base_stats({Stats.StatKey.HP_REGEN: 10.0})
	var arena := _build_arena_with_fake_boss()
	_boss_of(arena).healing_multiplier = 0.5
	_vitals_of(arena).take_damage(50.0)

	arena.run_frame_with_aim(1.0, LEFT_AIM)

	assert_almost_eq(_vitals_of(arena).hp, 55.0, 0.0001)


func test_the_healing_multiplier_scales_the_lifesteal() -> void:
	# Schaden 10, Lebensraub 50 %, Faktor 0,5: +2,5.
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 10.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := _build_arena_with_fake_boss()
	_boss_with_add_in_front(arena)
	_boss_of(arena).healing_multiplier = 0.5
	_vitals_of(arena).take_damage(50.0)

	_shoot_once(arena, BOSS_AIM)

	assert_almost_eq(_vitals_of(arena).hp, 52.5, 0.0001)


# --- Profil ---


func test_the_boss_gets_the_player_profile_before_the_fight_begins() -> void:
	# Ohne Ausrüstung: 2,1 Schaden pro Sekunde, 100 Leben, beide Verhältnisse 1.
	var arena := _build_arena_with_fake_boss()

	var profile := _boss_of(arena).profile
	assert_true(_boss_of(arena).had_profile_at_begin)
	assert_almost_eq(profile.damage_per_second, 2.1, 0.0001)
	assert_eq(profile.max_hp, 100.0)
	assert_almost_eq(profile.get_damage_ratio(), 1.0, 0.0001)
	assert_almost_eq(profile.get_hp_ratio(), 1.0, 0.0001)
