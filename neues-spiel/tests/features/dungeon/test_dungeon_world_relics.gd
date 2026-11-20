extends DungeonWorldTestCase

# PRD_Sockel_Praegen 7 und 12, Etappe 5: Geprägte Relikte am Item im aktiven Raster wirken im Lauf
# (Seherauge: +1 Karte, Magnetstein: Radius, Glutsplitter: Feuerball-Schaden); im Lager wirken sie
# nicht. Vorbereitung und Tab-Fenster zeigen sie, ein doppeltes ausgegraut.

const RING: String = "ring-1"
const SECOND_RING: String = "ring-2"


## Zwei Meisterwerk-Ringe: `RING` im aktiven Raster, `SECOND_RING` je nach `second_is_active`.
func _start_with_relics(
	ring_relics: Array[MintedRelic],
	second_relics: Array[MintedRelic] = [],
	second_is_active: bool = false
) -> void:
	var base := SaveData.create_new(game_content)
	var active := base.active_grid.duplicate()
	active.append(GridItemEntry.create(RING, "copper_ring", 7, 5, 0))
	var storage := base.storage_grid.duplicate()
	var second := GridItemEntry.create(
		SECOND_RING, "copper_ring", 6, 5 if second_is_active else 9, 0
	)
	if second_is_active:
		active.append(second)
	else:
		storage.append(second)
	var qualities: Dictionary[String, int] = {
		RING: ItemQuality.Tier.MASTERWORK, SECOND_RING: ItemQuality.Tier.MASTERWORK
	}
	var relics := RelicHoldings.create_empty().with_sockets(RING, ring_relics).with_sockets(
		SECOND_RING, second_relics
	)
	start_game_with(
		(
			base
			. with_active_grid(active)
			. with_storage_grid(storage)
			. with_quality_data(qualities, {} as Dictionary[String, String], base.quality_pity)
			. with_meta_progression(base.meta_progression.with_relics(relics))
		)
	)


func _minted(relic_id: String, t: float = 0.5) -> MintedRelic:
	var relic := GameState.game_content.relics.get_relic(relic_id)
	var rolls := PackedFloat32Array() if relic.rolls.is_empty() else PackedFloat32Array([t])
	return MintedRelic.create(relic_id, rolls)


func test_the_seer_eye_in_the_active_grid_adds_a_card() -> void:
	_start_with_relics([_minted("seherauge")] as Array[MintedRelic])

	var world := build_world()

	assert_eq(world.get_run().get_leveling().get_upgrades().extra_choices, 1)


func test_relics_in_the_storage_do_nothing() -> void:
	_start_with_relics([] as Array[MintedRelic], [_minted("seherauge")] as Array[MintedRelic])

	var world := build_world()

	assert_eq(world.get_run().get_leveling().get_upgrades().extra_choices, 0)
	assert_eq(world.get_loot().run_modifiers.pickup_radius_percent, 0.0)


func test_the_magnet_stone_and_the_ember_shard_reach_the_run() -> void:
	_start_with_relics(
		[_minted("magnetstein", 1.0), _minted("glutsplitter", 1.0)] as Array[MintedRelic]
	)
	var with_relics := build_world()
	var damage := with_relics._compute_fireball_stats().damage_per_hit
	_start_with_relics([] as Array[MintedRelic])
	var without := build_world()

	assert_almost_eq(with_relics.get_loot().run_modifiers.pickup_radius_percent, 0.6, 0.0001)
	assert_almost_eq(damage / without._compute_fireball_stats().damage_per_hit, 1.2, 0.0001)


func test_the_tab_window_and_the_preparation_show_the_relics() -> void:
	_start_with_relics(
		[_minted("glutsplitter", 0.7)] as Array[MintedRelic],
		[_minted("glutsplitter", 0.2)] as Array[MintedRelic],
		true
	)
	var preparation := (
		add_child_autofree(
			preload("res://src/features/dungeon/panel/consumable_preparation.tscn").instantiate()
		)
		as ConsumablePreparation
	)

	preparation.show_relics(GameState.get_active_relics(), GameState.game_content)

	var tooltips := preparation.get_relic_tooltips()
	assert_eq(tooltips.size(), 2)
	assert_string_contains(tooltips[0], "Feuerball verursacht 17 % (10–20 %) mehr Schaden.")
	assert_string_contains(tooltips[1], "doppelt – wirkt nicht")
	var world := build_world()
	var window := world.get_node("ScreenLayer/RunStatsWindow") as RunStatsWindow
	window.enable()
	window.open()
	var lines := window.get_line_texts()
	assert_has(lines, "Relikte")
	assert_has(lines, "Feuerball verursacht 17 % mehr Schaden.")
	assert_has(lines, "Glutsplitter (doppelt – wirkt nicht)")


func test_a_predestination_starts_the_run_with_its_ability() -> void:
	_start_with_relics([_minted("vorbestimmung_feuerwelle")] as Array[MintedRelic])

	var world := build_world()

	assert_true(world.is_ability_unlocked(DungeonAbility.Id.FIREWAVE))
	assert_eq(world.get_run().get_leveling().get_upgrades().get_stacks("fire_wave"), 1)


func test_the_ash_crown_leaves_burning_ground_after_a_fire_wave() -> void:
	_start_with_relics(
		[_minted("vorbestimmung_feuerwelle"), _minted("aschekrone", 1.0)] as Array[MintedRelic]
	)
	var world := build_world()
	var has_fields := false

	for frame in 120:
		world.run_frame(0.05)
		if not world._relic_behaviors.get_ash_fields().get_fields().is_empty():
			has_fields = true
			break

	assert_true(has_fields, "nach der ersten Welle liegt brennender Boden")


func test_the_greedy_hand_lowers_the_max_hp_in_the_dungeon() -> void:
	_start_with_relics([] as Array[MintedRelic])
	var normal_hp := build_world().get_player_vitals().max_hp
	_start_with_relics([_minted("gierige_hand", 0.5)] as Array[MintedRelic])

	var cursed_hp := build_world().get_player_vitals().max_hp

	assert_almost_eq(cursed_hp, normal_hp * 0.85, 0.01)
