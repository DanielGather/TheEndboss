extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 11 und 15): die Würfe des Archivars in der Simulation.

const BOSS_SCENE: String = "res://src/features/boss_arena/archivist_boss.tscn"
const ARENA: Vector2 = Vector2(1800.0, 1013.0)

var _content: GameContent
var _player: CircleHitbox = CircleHitbox.create(Vector2(900.0, 893.0), 20.0)
var _rng: RandomNumberGenerator


func before_each() -> void:
	_content = SaveFixture.load_content()
	_content.simulation = _content.simulation.duplicate() as SimulationAssumptionsConfig
	_rng = RandomNumberGenerator.new()
	_rng.seed = 4


func _set_all_dodges(chance: float) -> void:
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		_content.simulation.set(
			CombatMechanic.Kind.keys()[kind].to_lower() + "_dodge_chance", chance
		)


func _fighter(attack_damage: float = 1.0) -> SimulatedFighter:
	var stats := CharacterStats.compute_final_stats([], {}, _content)
	stats.attack_damage.total = attack_damage
	return SimulatedFighter.create(stats)


func _boss() -> SimulatedArchivist:
	var boss := (
		BossSimulationRunner.create_boss(
			"archivist", BossTierModifiers.neutral(), _fighter(), _content
		)
		as SimulatedArchivist
	)
	boss.set_hit_filter(_filter())
	return boss


func _filter() -> DodgeHitFilter:
	return DodgeHitFilter.create(
		_content.simulation, _rng, func() -> bool: return false, func() -> void: pass
	)


## Die Treffer einer Mechanik ab dem Sprung in diesen Abschnitt.
func _count(
	section: ArchivistSection.Section, seconds: float, mechanic: CombatMechanic.Kind
) -> int:
	var boss := _boss()
	boss._state.jump_to(section)
	var count := 0
	for step in roundi(seconds * 20.0):
		boss.advance(50.0, _player, ARENA, _rng)
		for hit in boss.pull_mechanic_hits():
			if hit.is_dodgeable and hit.mechanic == mechanic:
				count += 1
	return count


func test_lost_dice_hit_once_per_mechanic() -> void:
	_set_all_dodges(0.0)
	var section := ArchivistSection.Section
	var kind := CombatMechanic.Kind
	assert_eq(_count(section.OPENING, 30.0, kind.MIRROR_REFLECT), 1, "ein Schild")
	assert_eq(_count(section.DECAY, 40.0, kind.FLOOR_FALL), 3, "Schläge bei 5, 21 und 37 s")
	assert_eq(_count(section.CORRIDOR, 24.5, kind.CORRIDOR_PAGES), 4, "je Muster")
	assert_eq(_count(section.CORRIDOR, 24.5, kind.CORRIDOR_VOID), 1)
	assert_eq(_count(section.MAZE, 24.5, kind.MAZE_BEAM), 1)


func test_won_dice_hit_nothing() -> void:
	_set_all_dodges(1.0)
	var section := ArchivistSection.Section
	var kind := CombatMechanic.Kind
	assert_eq(_count(section.OPENING, 30.0, kind.MIRROR_REFLECT), 0)
	assert_eq(_count(section.DECAY, 40.0, kind.FLOOR_FALL), 0)
	assert_eq(_count(section.CORRIDOR, 24.5, kind.CORRIDOR_PAGES), 0)
	assert_eq(_count(section.MAZE, 24.5, kind.MAZE_BEAM), 0)


func test_a_forgotten_sign_kills() -> void:
	_set_all_dodges(1.0)
	_content.simulation.sigil_collapse_dodge_chance = 0.0
	assert_gte(_count(ArchivistSection.Section.DECAY, 54.0, CombatMechanic.Kind.SIGIL_COLLAPSE), 1)


func test_a_wrong_seal_hurts_and_mends_them_all() -> void:
	_set_all_dodges(1.0)
	var boss := _boss()
	boss._state.jump_to(ArchivistSection.Section.SEALS)
	for step in 80:
		boss.advance(50.0, _player, ARENA, _rng)
	var seals := boss._state.get_seals()
	for hit in 8:
		boss.take_damage_on(ArchivistState.FIRST_SEAL_ID + seals.get_next_seal(), 1.0)
	assert_eq(seals.get_number(seals.get_next_seal()), 2)
	_content.simulation.seal_backlash_dodge_chance = 0.0
	boss.advance(50.0, _player, ARENA, _rng)
	assert_eq(boss.pull_mechanic_hits().size(), 1)
	assert_eq(seals.get_number(seals.get_next_seal()), 1)


func test_whoever_stays_in_the_maze_dies_at_its_end() -> void:
	_set_all_dodges(1.0)
	_content.simulation.maze_escape_chance = 0.0
	var boss := _boss()
	boss._state.jump_to(ArchivistSection.Section.MAZE)
	for step in 499:
		boss.advance(50.0, _player, ARENA, _rng)
	assert_eq(boss.pull_mechanic_hits().size(), 0)
	for step in 3:
		boss.advance(50.0, _player, ARENA, _rng)
	assert_eq(boss.pull_mechanic_hits()[0].kind, MechanicHit.Kind.LETHAL)


func test_lanterns_are_no_targets_and_wrong_seals_are_walked_around() -> void:
	var boss := _boss()
	boss._state.jump_to(ArchivistSection.Section.DARKNESS)
	assert_eq(boss.get_targets().size(), 1)
	boss._state.jump_to(ArchivistSection.Section.SEALS)
	boss._state.advance(4000.0, _player, ARENA)
	var deflecting := 0
	for target in boss.get_targets():
		deflecting += 1 if boss.deflects_hit(target.target_id) else 0
	assert_eq(deflecting, 4, "der Boss und drei Siegel")


func test_the_fight_is_reproducible_and_winnable_without_mistakes() -> void:
	_set_all_dodges(1.0)
	_content.simulation.maze_escape_chance = 1.0
	var first := BossSimulationRunner.run_boss("archivist", 1, _fighter(), _content, 3)
	var second := BossSimulationRunner.run_boss("archivist", 1, _fighter(), _content, 3)
	assert_true(first.is_victory, "auch ohne Ausrüstung")
	assert_gt(first.fight_time_s, 330.0, "erst in Phase 3")
	assert_eq(first.fight_time_s, second.fight_time_s)
	assert_eq(first.dodges, second.dodges)


func test_the_simulation_uses_the_configs_of_the_scene() -> void:
	var boss := (load(BOSS_SCENE) as PackedScene).instantiate() as ArchivistBoss
	assert_eq(_content.simulation.archivist_gameplay, boss.gameplay_config)
	assert_eq(_content.simulation.archivist_visual, boss.visual_config)
	boss.free()
