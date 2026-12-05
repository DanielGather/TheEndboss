extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.2, Etappe 10): Ein gebundener Zauber im Boss-Stab wirkt
# im Dungeon nie von selbst, nur wenn ein Auslöser ihn zündet; dann einmal, mit 60 % seines Schadens
# (`BoundSpellConfig`), am Ziel des Auslösers. Die Unterstützungs-Runen des Stabs gelten nicht für
# ihn; er hat sein eigenes Element. Je Zauber ein Test. Den Auslöser feuert der Test von Hand (die
# Auslöser-Runen wirken ab Etappe 11).

const STAFF: String = "staff-bound"
const BOUND_CONFIG_PATH: String = "res://src/config/runes/bound_spell_config.tres"
const MAX_FRAMES: int = 200
const FRAME_MS: float = 16.0
const ENEMY_ID: String = "bound-target"

var _bound_config: BoundSpellConfig
## Die Welt des letzten `_assert_fires_once`.
var _last_world: DungeonWorld = null


func before_all() -> void:
	super.before_all()
	_bound_config = load(BOUND_CONFIG_PATH) as BoundSpellConfig


## Ein Boss-Stab mit `main` als Hauptzauber, `bound` im Bindungsplatz, dem Krit-Auslöser (ohne
## `with_trigger` keinem) und Schwerer Glut (Stufe 3, passt zu jedem Zauber) im ersten Platz.
func _start_with(
	main: StringName,
	bound: StringName,
	with_trigger: bool = true,
	passive_nodes: PackedStringArray = PackedStringArray()
) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"heavy_ember", 3)}
	var rune_set := StaffRuneSet.create(main, supports).with_bound_skill(bound)
	if with_trigger:
		rune_set = rune_set.with_trigger(&"trigger_crit", 1)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets)).with_passive_nodes(
				passive_nodes
			)
		)
	)


## Ein Gegner nah an der Figur (in Reichweite jedes Zaubers, im Puls).
func _targets_near(world: DungeonWorld, offset: Vector2) -> Array[TargetCandidate]:
	var position := world.get_player().position + offset
	return [TargetCandidate.create(ENEMY_ID, position, 20.0)] as Array[TargetCandidate]


## Spielt den gebundenen Zauber Bild für Bild (ohne die Welt), bis er getroffen hat; gibt die
## Treffer zurück (höchstens `MAX_FRAMES` Bilder).
func _hits_until_struck(world: DungeonWorld, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var bound := world._caster.get_bound()
	var hits: Array[AbilityHit] = []
	for _frame in MAX_FRAMES:
		bound.cast(FRAME_MS, targets, world._ability_character_stats)
		hits.append_array(bound.advance(FRAME_MS, targets, config.world_size, true))
		if not hits.is_empty():
			return hits
	return hits


## Der gebundene Zauber feuert einmal auf den Gegner und trifft ihn: mit seiner Quelle, seinem
## Element und (bei einem Treffer mit Schaden) dem Lebensraub-Anteil seiner Fähigkeit.
## `offset`: wo der Gegner neben der Figur steht (Geschosse starten an der Stabspitze davor).
func _assert_fires_once(
	main: StringName, bound_id: DungeonAbility.Id, offset: Vector2 = Vector2(150, 0)
) -> Array[AbilityHit]:
	var source := DungeonAbility.get_source_id(bound_id)
	_start_with(main, source)
	var world := build_world()
	_last_world = world
	var bound := world._caster.get_bound()
	assert_not_null(bound, "ein gebundener Zauber")
	if bound == null:
		return [] as Array[AbilityHit]
	var targets := _targets_near(world, offset)
	bound.fire(targets[0].position, ENEMY_ID)

	var hits := _hits_until_struck(world, targets)

	assert_false(hits.is_empty(), "%s trifft" % source)
	var element := game_content.dungeon.abilities.get_start_spell_def(bound_id).traits.get_element()
	for hit in hits:
		assert_eq(hit.source_ability_id, source)
		assert_eq(hit.target_id, ENEMY_ID)
		assert_eq(hit.element, element)
	return hits


func test_a_bound_fireball_flies_one_shot_at_the_target() -> void:
	_assert_fires_once(AbilityHit.SOURCE_PULSE, DungeonAbility.Id.FIREBALL)

	var main_shots := _last_world._caster._view.get_shots()
	assert_true(main_shots.get_flights().is_empty(), "eigene Geschosse, nicht die der Szene")


func test_a_bound_chain_lightning_strikes_from_the_target() -> void:
	_assert_fires_once(AbilityHit.SOURCE_FIREBALL, DungeonAbility.Id.CHAIN_LIGHTNING)


func test_a_bound_pulse_pulses_around_the_figure() -> void:
	_assert_fires_once(AbilityHit.SOURCE_FIREBALL, DungeonAbility.Id.PULSE, Vector2(40, 0))


func test_a_bound_frost_lance_is_frost_while_the_main_spell_is_fire() -> void:
	var hits := _assert_fires_once(AbilityHit.SOURCE_FIREBALL, DungeonAbility.Id.FROST_LANCE)

	assert_gt(hits[0].chill_factor, 1.0, "die Lanze füllt doppelte Kälte")
	var main_shots := _last_world._caster._view.get_shots()
	assert_null(main_shots.frost_lance, "der Feuerball bleibt ein Feuerball")
	assert_eq(main_shots.source_id, AbilityHit.SOURCE_FIREBALL)


func test_a_bound_ember_beam_burns_for_one_second_and_goes_out() -> void:
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_EMBER_BEAM)
	var world := build_world()
	var bound := world._caster.get_bound()
	var targets := _targets_near(world, Vector2(100, 0))
	bound.fire(targets[0].position, ENEMY_ID)

	var hits: Array[AbilityHit] = []
	var frames := ceili(_bound_config.beam_duration_ms / FRAME_MS) + 30
	for _frame in frames:
		bound.cast(FRAME_MS, targets, world._ability_character_stats)
		hits.append_array(bound.advance(FRAME_MS, targets, config.world_size, true))

	var abilities := game_content.dungeon.abilities
	var tick_ms := (
		AbilityStats
		. compute(
			abilities.ember_beam,
			world._ability_character_stats,
			[] as Array[AbilityUpgradeEffect],
			config.upgrade_limits
		)
		. cooldown_ms
	)
	assert_gt(hits.size(), 1, "mehrere Takte")
	assert_lte(hits.size(), ceili(_bound_config.beam_duration_ms / tick_ms) + 1, "nur eine Sekunde")
	for hit in hits:
		assert_eq(hit.source_ability_id, AbilityHit.SOURCE_EMBER_BEAM)
	assert_eq(world.get_player().channel_speed_factor, 1.0, "die Figur läuft nicht langsamer")
	assert_not_null(abilities.ember_beam)


func test_a_bound_ember_spirit_attacks_and_goes_out_after_its_lifetime() -> void:
	_assert_fires_once(AbilityHit.SOURCE_FIREBALL, DungeonAbility.Id.EMBER_SPIRITS)
	var bound := _last_world._caster.get_bound()
	assert_eq(bound.get_extra_spirit_count(), 1)

	var targets := _targets_near(_last_world, Vector2(40, 0))
	var frames := ceili(_bound_config.spirit_lifetime_ms / FRAME_MS) + 2
	for _frame in frames:
		bound.cast(FRAME_MS, targets, _last_world._ability_character_stats)
		bound.advance(FRAME_MS, targets, config.world_size, true)

	assert_eq(bound.get_extra_spirit_count(), 0, "nach seiner Lebenszeit erloschen")


func test_at_most_two_extra_spirits() -> void:
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_EMBER_SPIRITS)
	var world := build_world()
	var bound := world._caster.get_bound()
	var targets := _targets_near(world, Vector2(40, 0))

	for _trigger in 3:
		bound.fire(targets[0].position, ENEMY_ID)
		bound.cast(FRAME_MS, targets, world._ability_character_stats)

	assert_eq(bound.get_extra_spirit_count(), _bound_config.max_extra_spirits)


func test_a_bound_rune_mine_lies_at_the_target_and_explodes() -> void:
	_assert_fires_once(AbilityHit.SOURCE_FIREBALL, DungeonAbility.Id.RUNE_MINE)


func test_the_bound_spell_never_casts_by_itself() -> void:
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_PULSE)
	var world := build_world()
	var bound := world._caster.get_bound()
	var targets := _targets_near(world, Vector2(10, 0))

	var hits: Array[AbilityHit] = []
	for _frame in MAX_FRAMES:
		bound.cast(FRAME_MS, targets, world._ability_character_stats)
		hits.append_array(bound.advance(FRAME_MS, targets, config.world_size, true))

	assert_true(hits.is_empty())


func test_without_a_trigger_rune_there_is_no_bound_spell() -> void:
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_PULSE, false)
	var world := build_world()

	assert_null(world._caster.get_bound())


## 60 % des Schadens ohne die Runen des Stabs: Ein Puls trifft einen Gegner in seiner Mitte mit dem
## Schaden eines Treffers des Pulsschlags (Grundwerte der Fähigkeit und Endwerte, ohne Schwere Glut)
## mal `triggered_damage_percent`.
func test_a_triggered_spell_deals_sixty_percent_without_the_runes_of_the_staff() -> void:
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_PULSE)
	var world := build_world()
	var bound := world._caster.get_bound()
	var targets := _targets_near(world, Vector2.ZERO)
	bound.fire(targets[0].position, ENEMY_ID)

	var hits := _hits_until_struck(world, targets)

	var character_stats: AbilityCharacterStats = world._ability_character_stats
	var plain := AbilityStats.compute(
		game_content.dungeon.abilities.pulse,
		character_stats,
		[] as Array[AbilityUpgradeEffect],
		config.upgrade_limits
	)
	var crit_factor := character_stats.crit_damage if hits[0].is_crit else 1.0
	var expected := (
		plain.damage_per_hit * _bound_config.triggered_damage_percent / 100.0 * crit_factor
	)
	assert_almost_eq(hits[0].amount, expected, 0.001)
	var main := world._caster.compute_stats(character_stats)
	var main_plain := AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		character_stats,
		[] as Array[AbilityUpgradeEffect],
		config.upgrade_limits
	)
	assert_gt(main.damage_per_hit, main_plain.damage_per_hit, "Schwere Glut wirkt am Hauptzauber")


func test_the_world_applies_the_hits_of_the_bound_spell() -> void:
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	without_waves()
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(150, 0))
	enemy.hp = 1000000.0
	world._caster.get_bound().fire(enemy.position, str(enemy.id))

	var frames := 0
	while enemy.hp >= 1000000.0 and frames < MAX_FRAMES:
		world.run_frame(FRAME_S)
		frames += 1

	assert_lt(frames, MAX_FRAMES, "der Kettenblitz hat getroffen")


func test_the_dev_button_fires_the_bound_spell_at_the_figure() -> void:
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	without_waves()
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_PULSE)
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(40, 0))
	enemy.hp = 1000000.0

	assert_true(world._dev_panel.fire_bound_spell())
	var frames := 0
	while enemy.hp >= 1000000.0 and frames < MAX_FRAMES:
		world.run_frame(FRAME_S)
		frames += 1

	assert_lt(frames, MAX_FRAMES, "der Puls hat getroffen")


func test_without_a_bound_spell_the_dev_button_does_nothing() -> void:
	var world := build_world()

	assert_false(world._dev_panel.fire_bound_spell())


## Auch das Geschoss hat 60 % und nur eines fliegt; Schwere Glut im Stab wirkt nicht.
func test_a_bound_fireball_deals_sixty_percent_without_the_runes_of_the_staff() -> void:
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL)
	var world := build_world()
	var bound := world._caster.get_bound()
	var targets := _targets_near(world, Vector2(150, 0))
	bound.fire(targets[0].position, ENEMY_ID)
	bound.cast(FRAME_MS, targets, world._ability_character_stats)

	assert_eq(bound._shots_view.get_shots().get_flights().size(), 1, "ein Geschoss")
	var hits := _hits_until_struck(world, targets)
	var character_stats: AbilityCharacterStats = world._ability_character_stats
	var plain := AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		character_stats,
		[] as Array[AbilityUpgradeEffect],
		config.upgrade_limits
	)
	var crit_factor := character_stats.crit_damage if hits[0].is_crit else 1.0
	var expected := (
		plain.damage_per_hit * _bound_config.triggered_damage_percent / 100.0 * crit_factor
	)
	assert_almost_eq(hits[0].amount, expected, 0.001)


## Knoten des Passivbaums gelten für den gebundenen Zauber, wo sie zu seinen Tags passen: Der
## Begleiter-Knoten „Gefolge“ stärkt gebundene Glutgeister, einen gebundenen Pulsschlag nicht.
func test_passive_nodes_apply_where_they_fit_the_tags_of_the_bound_spell() -> void:
	var path := PassiveTree.build(game_content.passive_tree).path_to(
		PackedStringArray(), "gefolge:notable"
	)
	assert_true(path.has("gefolge:notable"))
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_PULSE, true, path)
	var pulse_effects := GameState.get_bound_spell().effects.size()

	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_EMBER_SPIRITS, true, path)
	var spirit_effects := GameState.get_bound_spell().effects.size()

	assert_gt(spirit_effects, pulse_effects)
