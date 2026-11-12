extends ArenaEncounterTestCase

# Neu, ohne Vorbild in TheIdle (PRD Crafting-Qualität 7.4, Etappe 6): Unten im Boss-Kampf zeigt eine
# kleine Leiste die Kunstwerk-Effekte des aktiven Rasters; ein Kunstwerk im Lager zählt nicht. Die
# Effekte wirken noch nicht. Die Leiste verschwindet mit der Entscheidung wie die Fähigkeitenleiste.


func _bar_of(arena: BossArena) -> ArtworkEffectBar:
	return arena.get_node("%ArtworkEffectBar") as ArtworkEffectBar


func _start_with_artwork_in(grid_name: String) -> void:
	var ring := GridItemEntry.create("crafted-0", "copper_ring", 0, 0, 0)
	var entries: Array[GridItemEntry] = [ring]
	var save := SaveData.create_new(game_content)
	save = save.with_active_grid([] as Array[GridItemEntry])
	save = save.with_storage_grid([] as Array[GridItemEntry])
	if grid_name == "active":
		save = save.with_active_grid(entries)
	else:
		save = save.with_storage_grid(entries)
	var qualities: Dictionary[String, int] = {"crafted-0": ItemQuality.Tier.ARTWORK}
	var effects: Dictionary[String, String] = {"crafted-0": "ember_core"}
	start_game_with(save.with_quality_data(qualities, effects, save.quality_pity))


func test_an_artwork_in_the_active_grid_shows_a_chip() -> void:
	_start_with_artwork_in("active")
	var arena := build_arena_with_boss()

	assert_true(_bar_of(arena).visible)
	assert_eq(_bar_of(arena).get_chip_names(), ["Glutkern"] as Array[String])


func test_the_bar_sits_at_the_bottom_left_beside_the_ability_bar() -> void:
	_start_with_artwork_in("active")
	var arena := build_arena_with_boss()
	var bar := _bar_of(arena)

	assert_eq(bar.size_flags_horizontal, Control.SIZE_SHRINK_BEGIN)
	assert_eq(bar.size_flags_vertical, Control.SIZE_SHRINK_END)
	assert_not_null(bar.find_parent("HudLayer"))
	assert_ne(bar.get_parent(), (arena.get_node("%AbilityBar") as Node).get_parent())


func test_an_artwork_in_the_storage_shows_nothing() -> void:
	_start_with_artwork_in("storage")
	var arena := build_arena_with_boss()

	assert_false(_bar_of(arena).visible)


func test_the_bar_disappears_with_the_decision() -> void:
	_start_with_artwork_in("active")
	var arena := build_arena_with_boss()
	kill_the_player(arena)

	run_frames(arena, 1, AIM)

	assert_false(_bar_of(arena).visible)


func test_an_effect_hit_counts_as_damage_dealt() -> void:
	var arena := build_arena_with_boss()
	var weapon := arena.get_node("%Fireballs") as FireballWeapon

	weapon.effect_hit_registered.emit(
		Vector2(900.0, 300.0), DamageRoll.create(7.0, false), 0.3, BossCharacter.BOSS_TARGET_ID
	)

	assert_eq(arena.get_damage_dealt(), 7.0)
