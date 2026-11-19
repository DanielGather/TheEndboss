extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.5, 3.6 und 11): die Spielwerte
# von Knochengefängnis und Schildträger. Die Werte sind die des PRD; Werte, die es nicht nennt
# (erster Einsatz, Abstand nebeneinander, Abstand des Spawns zur Figur), sind in Etappe 5
# festgelegt. Kaputte Werte meldet `validate()`. Seit dem 19.11.2026 sind beide schwerer (Daniel:
# Seelenhirte erst mit Endgear schaffbar): mehr Leben und schon in Phase 1.


func _config() -> SoulShepherdGameplayConfig:
	return SoulShepherdFixture.gameplay_config()


## Die echte Config (nur lesen): Die Kopie der Fixture behält für die Mechanik-Tests die Zahlen des
## PRD.
func _shipped() -> SoulShepherdGameplayConfig:
	return load(SoulShepherdFixture.GAMEPLAY_PATH) as SoulShepherdGameplayConfig


func _assert_rejected(config: SoulShepherdGameplayConfig, expected_text: String) -> void:
	assert_string_contains(" ".join(config.validate()), expected_text)


func test_the_bone_cage_is_that_of_the_prd() -> void:
	var config := _shipped()
	var cage := config.bone_cage

	assert_true(cage.enabled)
	assert_eq(cage.cast_s, 1.0)
	assert_eq(cage.radius, 70.0)
	assert_eq(cage.hp, 15.0)
	assert_eq(cage.fuse_s, 4.5)
	assert_eq(cage.blast_radius, 90.0)
	assert_eq(cage.blast_damage, 45.0)
	assert_eq(cage.cooldown_s_by_phase, [26.0, 22.0, 20.0] as Array[float])
	assert_eq(cage.first_cast_s, 8.0, "festgelegt in Etappe 5")
	assert_true(cage.is_available_in(BossPhase.Phase.ONE))
	assert_true(cage.is_available_in(BossPhase.Phase.TWO))
	assert_true(config.grave_field.pauses_while_player_caged)


func test_the_shield_bearer_is_that_of_the_prd() -> void:
	var bearer := _shipped().shield_bearer

	assert_true(bearer.enabled)
	assert_eq(bearer.hp, 25.0)
	assert_eq(bearer.speed, 150.0)
	assert_eq(bearer.hitbox_radius, 30.0)
	assert_eq(bearer.guard_distance_from_boss, 130.0)
	assert_eq(bearer.spawn_warning_s, 1.0)
	assert_eq(bearer.cooldown_s_by_phase, [40.0, 35.0, 30.0] as Array[float])
	assert_eq(bearer.max_alive_by_phase, [1, 1, 2] as Array[int])
	assert_eq(bearer.first_spawn_s, 5.0, "festgelegt in Etappe 5")
	assert_eq(bearer.guard_spacing, 64.0, "festgelegt in Etappe 5")
	assert_eq(bearer.min_spawn_distance_from_player, 300.0, "festgelegt in Etappe 5")
	assert_true(bearer.is_available_in(BossPhase.Phase.ONE))
	assert_eq(bearer.get_max_alive(BossPhase.Phase.THREE), 2)


func test_bad_cage_and_bearer_values_are_rejected() -> void:
	var config := _config()
	config.bone_cage.radius = 0.0
	config.bone_cage.fuse_s = -1.0
	config.bone_cage.cooldown_s_by_phase = [0.0, 24.0] as Array[float]
	config.shield_bearer.speed = 0.0
	config.shield_bearer.max_alive_by_phase = [0, 1, -1] as Array[int]
	config.shield_bearer.spawn_attempts = 0

	_assert_rejected(config, "bone_cage: radius")
	_assert_rejected(config, "bone_cage: fuse_s")
	_assert_rejected(config, "bone_cage: cooldown_s_by_phase")
	_assert_rejected(config, "shield_bearer: speed")
	_assert_rejected(config, "shield_bearer: max_alive_by_phase")
	_assert_rejected(config, "shield_bearer: spawn_attempts")


func test_missing_cage_and_bearer_are_reported() -> void:
	var config := _config()
	config.bone_cage = null
	config.shield_bearer = null

	_assert_rejected(config, "bone_cage fehlt")
	_assert_rejected(config, "shield_bearer fehlt")
