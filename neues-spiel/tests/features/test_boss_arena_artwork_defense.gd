extends ArenaEncounterTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2 und 7.4, Etappe 8): Im Boss-Kampf nimmt das
# Funkenschild die ersten 5 Treffer auf (der Boss ignoriert Unverwundbarkeit, das Schild hat sein
# eigenes Fenster), die Phönixfeder fängt den ersten Tod ab (30 % Leben, Unverwundbarkeit,
# Explosion mit Zusatzschaden am Boss im Radius). Die Leiste zeigt Ladungen und die verbrauchte
# Feder.


func _bar_of(arena: BossArena) -> ArtworkEffectBar:
	return arena.get_node("%ArtworkEffectBar") as ArtworkEffectBar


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


func _deadly_hit(arena: BossArena) -> void:
	arena._damage_player(arena.get_player_vitals().max_hp * 10.0)


func test_without_the_effect_a_hit_does_damage() -> void:
	var arena := build_arena_with_boss()

	arena._damage_player(20.0)

	var vitals := arena.get_player_vitals()
	assert_eq(vitals.hp, vitals.max_hp - 20.0)


func test_the_shield_absorbs_five_hits_and_the_bar_counts_down() -> void:
	_start_with_effects(["spark_shield"] as Array[String])
	var arena := build_arena_with_boss()
	var vitals := arena.get_player_vitals()
	assert_has(_bar_of(arena).get_chip_names(), "Funkenschild 5/5")

	for hit in 5:
		arena._damage_player(20.0)
		arena._defense.tick(400.0)

	assert_eq(vitals.hp, vitals.max_hp)
	assert_has(_bar_of(arena).get_chip_names(), "Funkenschild 0/5")
	arena._damage_player(20.0)
	assert_eq(vitals.hp, vitals.max_hp - 20.0, "danach gilt der Schaden")


func test_hits_in_the_same_moment_cost_one_charge() -> void:
	_start_with_effects(["spark_shield"] as Array[String])
	var arena := build_arena_with_boss()

	for hit in 3:
		arena._damage_player(20.0)

	assert_eq(arena._defense.get_charges(), 4)
	assert_has(_bar_of(arena).get_chip_names(), "Funkenschild 4/5")


func test_the_feather_revives_the_player_with_30_percent() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var arena := build_arena_with_boss()
	var vitals := arena.get_player_vitals()

	_deadly_hit(arena)
	run_frames(arena, 1, AIM)

	assert_almost_eq(vitals.hp, vitals.max_hp * 0.3, 0.5)
	assert_true(vitals.is_invulnerable())
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING)


func test_the_used_feather_is_shown_in_the_bar() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var arena := build_arena_with_boss()
	assert_has(_bar_of(arena).get_chip_names(), "Phönixfeder")

	_deadly_hit(arena)

	assert_has(_bar_of(arena).get_chip_names(), "Phönixfeder (verbraucht)")


func test_the_second_deadly_hit_ends_the_fight() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var arena := build_arena_with_boss()
	_deadly_hit(arena)
	arena.get_player_vitals().tick(5000.0)

	_deadly_hit(arena)
	run_frames(arena, 1, AIM)

	assert_eq(arena.get_player_vitals().hp, 0.0)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.DEFEAT)


func test_the_explosion_hurts_the_boss_when_he_is_in_the_radius() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var arena := build_arena_with_boss()
	arena._player.place_at(arena._boss.get_hitbox().center + Vector2(100.0, 0.0))

	_deadly_hit(arena)

	assert_gt(arena.get_damage_dealt(), 0.0)


func test_the_explosion_misses_a_boss_far_away() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var arena := build_arena_with_boss()
	arena._player.place_at(arena._boss.get_hitbox().center + Vector2(900.0, 0.0))

	_deadly_hit(arena)

	assert_eq(arena.get_damage_dealt(), 0.0)
