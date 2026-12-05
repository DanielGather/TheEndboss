extends ArenaEncounterTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2, Etappe 9): Im Boss-Kampf erhöht Schmelzpunkt den
# Schaden mit jedem Treffer um 3 % (Stapel verfallen nach 3 s), und Krit-Glut verkürzt nach einem
# Krit die Abklingzeiten von Feuerball und Blink um 150 ms.


func _start_with_effects(effect_ids: Array[String]) -> void:
	var entries: Array[GridItemEntry] = []
	var qualities: Dictionary[String, int] = {}
	var assigned: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		entries.append(GridItemEntry.create(instance_id, "copper_ring", index, 0, 0))
		qualities[instance_id] = ItemQuality.Tier.ARTWORK
		assigned[instance_id] = effect_ids[index]
	var save := SaveData.create_new(game_content)
	save = save.with_active_grid(entries)
	save = save.with_storage_grid([] as Array[GridItemEntry])
	start_game_with(save.with_quality_data(qualities, assigned, save.quality_pity))


func _hit(
	arena: BossArena, damage: float, is_crit: bool, target_id: int = BossCharacter.BOSS_TARGET_ID
) -> void:
	arena._on_effect_hit(Vector2(900.0, 300.0), DamageRoll.create(damage, is_crit), 0.0, target_id)


func test_without_effects_the_damage_stays() -> void:
	var arena := build_arena_with_boss()

	_hit(arena, 100.0, false)
	_hit(arena, 100.0, false)

	assert_eq(arena.get_damage_dealt(), 200.0)


func test_melting_point_raises_the_damage_with_each_hit() -> void:
	_start_with_effects(["melting_point"] as Array[String])
	var arena := build_arena_with_boss()

	_hit(arena, 100.0, false)
	_hit(arena, 100.0, false)
	_hit(arena, 100.0, false)

	assert_almost_eq(arena.get_damage_dealt(), 309.0, 0.001, "100 + 103 + 106")


func test_the_melting_stacks_count_per_target() -> void:
	# PRD Seelenhirte, Abschnitt 6: Zwei Treffer auf den Boss, dann einer auf ein anderes Ziel, das
	# noch keinen Stapel hat.
	_start_with_effects(["melting_point"] as Array[String])
	var arena := build_arena_with_boss()

	_hit(arena, 100.0, false)
	_hit(arena, 100.0, false)
	_hit(arena, 100.0, false, 5)

	assert_almost_eq(arena.get_damage_dealt(), 303.0, 0.001, "100 + 103, dann neues Ziel: 100")


func test_the_melting_stacks_decay_in_the_fight() -> void:
	_start_with_effects(["melting_point"] as Array[String])
	var arena := build_arena_with_boss()
	_hit(arena, 100.0, false)
	_hit(arena, 100.0, false)

	arena._offense.tick(3000.0)
	_hit(arena, 100.0, false)

	assert_almost_eq(
		arena.get_damage_dealt(), 303.0, 0.001, "100 + 103, dann verfallen: wieder 100"
	)


func test_a_crit_shortens_fireball_and_blink_cooldowns() -> void:
	_start_with_effects(["crit_ember"] as Array[String])
	var arena := build_arena_with_boss()
	var weapon := arena.get_node("%Fireballs") as FireballWeapon
	weapon.get_cooldown().start_ms(1000.0)
	arena._blink.cooldown.start_ms(1000.0)

	_hit(arena, 100.0, true)

	assert_eq(weapon.get_cooldown().get_remaining_ms(), 850.0)
	assert_eq(arena._blink.cooldown.get_remaining_ms(), 850.0)


func test_the_last_spark_turns_every_hit_into_a_crit() -> void:
	# PRD Schmiede-Kunstwerke 3, Runde 3: Letzter Funke macht jeden Treffer kritisch (Regel 9: mit
	# dem Krit-Schaden aus den Endwerten).
	_start_with_effects(["last_spark"] as Array[String])
	var arena := build_arena_with_boss()
	_hit(arena, 100.0, false)
	assert_eq(arena.get_damage_dealt(), 100.0, "noch nicht ausgelöst")

	arena._offense.on_player_damaged(0.2)
	_hit(arena, 100.0, false)

	assert_almost_eq(
		arena.get_damage_dealt(), 100.0 + 100.0 * arena._caster.get_stats().crit_damage, 0.001
	)


func test_a_blink_with_phase_ember_leaves_a_trail_from_start_to_target() -> void:
	_start_with_effects(["phase_ember"] as Array[String])
	var arena := build_arena_with_boss()
	var start := player_of(arena).position
	Input.action_press(&"move_right")

	arena.try_blink()
	Input.action_release(&"move_right")

	var trails := arena._actives._phase.get_trails()
	assert_eq(trails.size(), 1)
	assert_eq(trails[0].start, start)
	assert_eq(trails[0].end, player_of(arena).position)


func test_after_a_blink_the_mirror_image_fires_a_second_fireball() -> void:
	_start_with_effects(["mirror_image"] as Array[String])
	var arena := build_arena_with_boss()
	var weapon := arena.get_node("%Fireballs") as FireballWeapon
	Input.action_press(&"move_right")
	arena.try_blink()
	Input.action_release(&"move_right")

	arena._caster.launch_at(Vector2(900.0, 300.0))

	assert_eq(weapon.get_projectiles().size(), 2, "Figur und Abbild")


func test_a_normal_hit_does_not_shorten_the_cooldowns() -> void:
	_start_with_effects(["crit_ember"] as Array[String])
	var arena := build_arena_with_boss()
	arena._blink.cooldown.start_ms(1000.0)

	_hit(arena, 100.0, false)

	assert_eq(arena._blink.cooldown.get_remaining_ms(), 1000.0)
