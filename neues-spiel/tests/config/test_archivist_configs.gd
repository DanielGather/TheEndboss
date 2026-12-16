extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 8.1, 12 und 15): Configs und Sprites des Archivars. Werte aus
# dem PRD; zu jeder der neun Regeln der Schaffbarkeit ein Test mit kaputtem Wert.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VISUAL: String = "res://src/config/archivist/archivist_visual_config.tres"
const UI: String = "res://src/config/archivist/archivist_ui_config.tres"
const ARENA: String = "res://src/config/archivist/archivist_arena_config.tres"
const FireballConfigResource = preload("res://src/config/fireball_config.tres")
const BlinkConfigResource = preload("res://src/config/blink_config.tres")

var gameplay: ArchivistGameplayConfig
var visual: ArchivistVisualConfig


func before_each() -> void:
	gameplay = (load(GAMEPLAY) as ArchivistGameplayConfig).duplicate(true)
	visual = load(VISUAL) as ArchivistVisualConfig


func _baseline() -> PlayerBaseline:
	var arena := load(ARENA) as ArenaConfig
	return PlayerBaseline.from_configs(
		SaveFixture.load_content().character_config,
		FireballConfigResource.base_cooldown_s,
		BlinkConfigResource.distance,
		18.0,
		arena.get_size()
	)


func _assert_broken(problem_part: String) -> void:
	var problems := ArchivistFeasibility.find_problems(gameplay, _baseline())
	assert_string_contains(" ".join(problems), problem_part)


func test_all_files_are_valid() -> void:
	assert_eq(gameplay.validate(), [] as Array[String])
	assert_eq(visual.validate(), [] as Array[String])
	for path: String in [
		"res://src/config/archivist/archivist_rune_visual_config.tres",
		"res://src/config/archivist/archivist_mirror_visual_config.tres",
		"res://src/config/archivist/archivist_seal_visual_config.tres",
		"res://src/config/archivist/archivist_sigil_visual_config.tres",
		"res://src/config/archivist/archivist_collapse_visual_config.tres",
		"res://src/config/archivist/archivist_escape_visual_config.tres",
		"res://src/config/archivist/archivist_darkness_visual_config.tres",
	]:
		assert_eq(load(path).call(&"validate"), [] as Array[String], path)
	assert_eq(ArchivistRuneVisualConfig.new().validate().size(), 3, "drei Clips")
	assert_eq((load(UI) as ArchivistUiConfig).validate(), [] as Array[String])
	assert_eq((load(ARENA) as ArenaConfig).validate(), [] as Array[String])


func test_the_start_values_come_from_the_prd() -> void:
	assert_eq(gameplay.life.max_hp, 500.0)
	assert_eq(gameplay.life.phase_floors, [0.7, 0.4] as Array[float])
	assert_eq(gameplay.timeline.enrage_at_s, 480.0)
	assert_eq(gameplay.hitbox_radius, 33.0)
	assert_eq((load(ARENA) as ArenaConfig).get_size(), Vector2(1824.0, 1008.0))
	var cooldowns: Array[float] = []
	for phase: ArchivistPhase.Phase in ArchivistPhase.Phase.values():
		var orb := gameplay.bolt.get_for_phase(phase)
		cooldowns.append(orb.cooldown_s if orb != null else 0.0)
	assert_eq(cooldowns, [3.0, 4.0, 2.6, 0.0, 0.0, 2.8] as Array[float])
	assert_eq(gameplay.bolt.darkness.speed_px_per_sec, 220.0)
	assert_eq(gameplay.bolt.opening.count, 3)
	assert_eq(gameplay.bolt.opening.spread_deg, 14.0)


func test_there_is_one_hard_version_with_conditions_on_top() -> void:
	var encounter := SaveFixture.load_content().get_boss_encounter("archivist")
	assert_true(encounter.has_fixed_black_ember)
	assert_eq(
		(
			BossConditionSet
			. create(PackedStringArray(), encounter.tiers, SaveFixture.load_content().boss_affixes)
			. recommended_power
		),
		encounter.tiers.base_recommended_power
	)
	var lengths: Array[int] = []
	for phase in gameplay.rune_sequence.phases:
		lengths.append(phase.length)
	assert_eq(lengths, [4, 5, 6] as Array[int])
	assert_eq(gameplay.sigil.show_s, 2.2)
	assert_eq(gameplay.seals.order_step_s, 0.5)
	assert_eq(gameplay.darkness.player_light_radius, 140.0)
	assert_eq(gameplay.maze.beam_speed, 170.0)


func test_missing_parts_and_bad_values_are_reported() -> void:
	gameplay.sigil = null
	gameplay.life.max_hp = 0.0
	gameplay.life.phase_floors = [0.4, 0.7] as Array[float]
	gameplay.timeline.enrage_at_s = 330.0
	gameplay.bolt.seals = null
	var problems := " ".join(gameplay.validate())

	for part: String in [
		"sigil fehlt", "max_hp", "phase_floors", "keine Zeit für Phase 3", "bolt: seals fehlt"
	]:
		assert_string_contains(problems, part)


func test_an_empty_gameplay_config_reports_every_part() -> void:
	assert_eq(ArchivistGameplayConfig.new().validate().size(), 13, "12 Teile, Grenzen")


func test_the_clips_have_the_frames_of_the_prd() -> void:
	var frames: Dictionary[StringName, int] = {
		&"idle": 6,
		&"walk": 8,
		&"attack01": 10,
		&"rune_hold": 1,
		&"attack02": 5,
		&"channel": 4,
		&"attack02_end": 3,
		&"shield_up": 4,
		&"shield_loop": 4,
		&"hurt": 4,
		&"death": 10
	}
	var clips := visual.get_body_clips()
	assert_eq(clips.size(), frames.size())
	for clip_name in frames:
		assert_eq(clips[clip_name].frames.size(), frames[clip_name], clip_name)
	assert_eq(visual.attack01_release_frame, 7)
	assert_eq(visual.rune_hold.frames, [4] as Array[int])


func test_the_sheets_have_the_frames_of_the_prd() -> void:
	var sheets: Dictionary[StringName, int] = {
		&"idle": 6,
		&"walk": 8,
		&"attack01": 10,
		&"attack02": 12,
		&"shield_up": 8,
		&"hurt": 4,
		&"death": 10
	}
	for clip_name in sheets:
		var sheet := visual.get_body_clips()[clip_name].sheet
		assert_eq(sheet.get_width() / visual.frame_size, sheets[clip_name], clip_name)


func test_every_state_has_a_clip() -> void:
	for state: ArchivistAnimation.State in ArchivistAnimation.State.values():
		assert_true(
			visual.get_body_clips().has(ArchivistAnimation.get_clip_name(state)), str(state)
		)


func test_a_release_frame_outside_the_attack_is_rejected() -> void:
	var broken := visual.duplicate() as ArchivistVisualConfig
	broken.attack01_release_frame = 11

	assert_string_contains(" ".join(broken.validate()), "attack01_release_frame")


func test_the_real_config_is_feasible() -> void:
	assert_eq(ArchivistFeasibility.find_problems(gameplay, _baseline()), [] as Array[String])


func test_rule_1_wave_gap() -> void:
	gameplay.rune_sequence.phases[1].wave_gap_s = 1.1
	_assert_broken("Runenfolge 2: Der Abstand")


func test_rule_2_way_to_the_first_field() -> void:
	gameplay.rune_sequence.gather_s = 0.1
	gameplay.rune_sequence.phases[0].light_s = 0.1
	gameplay.rune_sequence.announce_s = 0.1
	_assert_broken("Das erste Feld ist zu weit")


func test_rule_3_seals() -> void:
	gameplay.seals.hits = 15
	_assert_broken("Siegel")


func test_rule_4_crystals() -> void:
	gameplay.sigil.window_s = 6.5
	_assert_broken("Kristalle")


func test_rule_5_corridor() -> void:
	gameplay.corridor.scroll_speed = 340.0
	_assert_broken("Korridor")


func test_rule_6_maze_path_and_beam() -> void:
	gameplay.maze.max_path_length = 6100.0
	_assert_broken("Labyrinth: Der längste Weg")
	gameplay.maze.beam_speed = 200.0
	_assert_broken("Labyrinth: Der Suchstrahl")


func test_rule_7_light() -> void:
	gameplay.darkness.player_light_radius = 130.0
	_assert_broken("Dunkelheit")


func test_rule_8_life_of_phase_three() -> void:
	gameplay.life.max_hp = 520.0
	_assert_broken("Phase 3")


func test_rule_9_floor() -> void:
	gameplay.floor_collapse.max_void_share = 0.5
	_assert_broken("zu viel Abgrund")
	gameplay.rune_sequence.phases[1].grid_size = 2
	_assert_broken("zu wenig heile Runenfelder")
