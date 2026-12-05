extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.2, Etappe 10): Ein gebundener Zauber im Boss-Stab wirkt
# im Boss-Kampf nie von selbst, nur wenn ein Auslöser ihn zündet; dann einmal, mit 60 % seines
# Schadens (`BoundSpellConfig`), am Ziel des Auslösers. Die Runen des Stabs gelten nicht für ihn; er
# hat sein eigenes Element. Je Zauber ein Test am Übungsziel. Den Auslöser feuert der Test von Hand.

const STAFF: String = "staff-bound"
const BOUND_CONFIG_PATH: String = "res://src/config/runes/bound_spell_config.tres"
const MINE_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const MAX_FRAMES: int = 400
## Wohin die Maus zeigt, solange niemand `fire` drückt (weit weg vom Ziel).
const IDLE_AIM: Vector2 = Vector2(100.0, 902.0)

var _bound_config: BoundSpellConfig


func before_all() -> void:
	super.before_all()
	_bound_config = load(BOUND_CONFIG_PATH) as BoundSpellConfig


## Ein Boss-Stab mit `main` als Hauptzauber, `bound` gebunden, dem Krit-Auslöser und Schwerer Glut
## (Stufe 3, passt zu jedem Zauber) im ersten Platz.
func _start_with(main: StringName, bound: StringName) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"heavy_ember", 3)}
	var rune_set := StaffRuneSet.create(main, supports).with_bound_skill(bound)
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: rune_set.with_trigger(&"trigger_crit", 1)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


## Eine Arena, die Figur dicht links vom Übungsziel. `without_crits`: Krit-Chance 0 in den
## Basiswerten.
func _arena_with(main: StringName, bound: StringName, without_crits: bool = false) -> BossArena:
	if without_crits:
		use_base_stats({Stats.StatKey.CRIT_CHANCE: 0.0})
	_start_with(main, bound)
	var arena := build_arena()
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-140, 0))
	assert_not_null(arena._caster.get_bound(), "ein gebundener Zauber")
	return arena


## Wie `_arena_with`; der gebundene Zauber feuert auf das Ziel. Spielt Frames ohne `fire`, bis das
## Ziel getroffen ist (höchstens `MAX_FRAMES`).
func _fire_at_the_target(
	main: StringName, bound: StringName, without_crits: bool = false
) -> BossArena:
	var arena := _arena_with(main, bound, without_crits)
	return _fire_and_wait(arena, bound)


func _fire_and_wait(arena: BossArena, bound: StringName) -> BossArena:
	var bound_caster := arena._caster.get_bound()
	if bound_caster == null:
		return arena
	bound_caster.fire(target_of(arena).get_hitbox().center)
	var frames := 0
	while target_of(arena).state.hit_count == 0 and frames < MAX_FRAMES:
		arena.run_frame_with_aim(FRAME_S, IDLE_AIM)
		frames += 1
	assert_lt(frames, MAX_FRAMES, "%s trifft das Ziel" % bound)
	return arena


func test_a_bound_fireball_flies_at_the_target() -> void:
	var arena := _fire_at_the_target(AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_FIREBALL)

	assert_true(weapon_of(arena).get_volley().get_flights().is_empty(), "nicht die Hauptwaffe")


func test_a_bound_chain_lightning_strikes_the_target() -> void:
	_fire_at_the_target(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_CHAIN_LIGHTNING)


func test_a_bound_pulse_pulses_around_the_figure() -> void:
	_fire_at_the_target(AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_PULSE)


func test_a_bound_frost_lance_fills_the_frost_gauge_while_the_main_spell_is_lightning() -> void:
	var arena := _fire_at_the_target(
		AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_FROST_LANCE
	)

	var conditions := arena._conditions.get_conditions().get_target(BossArena.PRACTICE_TARGET_ID)
	assert_gt(conditions.frost.frost, 0.0, "Frost am Ziel")
	assert_eq(conditions.shock.remaining_ms, 0.0, "kein Schock: nicht das Element des Hauptzaubers")


func test_a_bound_ember_beam_burns_for_one_second() -> void:
	var arena := _fire_at_the_target(
		AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_EMBER_BEAM
	)
	var frames := ceili(_bound_config.beam_duration_ms / (FRAME_S * 1000.0)) + 30
	run_frames(arena, frames, IDLE_AIM)
	var hit_count := target_of(arena).state.hit_count

	run_frames(arena, 60, IDLE_AIM)

	assert_gt(hit_count, 0)
	assert_eq(
		target_of(arena).state.hit_count, hit_count, "der Strahl ist aus (Brand brennt weiter)"
	)
	assert_eq(player_of(arena).channel_speed_factor, 1.0, "die Figur läuft nicht langsamer")


func test_a_bound_ember_spirit_attacks_the_target() -> void:
	var arena := _fire_at_the_target(
		AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_EMBER_SPIRITS
	)

	assert_eq(arena._caster.get_bound().get_extra_spirit_count(), 1)


func test_a_bound_rune_mine_explodes_at_the_target() -> void:
	_fire_at_the_target(AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_RUNE_MINE)


func test_the_bound_spell_never_casts_by_itself() -> void:
	_start_with(AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_PULSE)
	var arena := build_arena()
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-100, 0))

	run_frames(arena, 120, IDLE_AIM)

	assert_eq(target_of(arena).state.hit_count, 0)


## 60 % ohne die Runen des Stabs: Eine Runenmine am Ziel trifft es mit dem Angriffsschaden mal
## `base_damage_factor` der Config mal `triggered_damage_percent` (ohne Krit, ohne Schwere Glut).
func test_a_triggered_spell_deals_sixty_percent_without_the_runes_of_the_staff() -> void:
	var mine := load(MINE_PATH) as RuneMineConfig

	var arena := _fire_at_the_target(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_RUNE_MINE, true)

	var expected := (
		GameState.get_final_stats().attack_damage.total
		* mine.base_damage_factor
		* _bound_config.triggered_damage_percent
		/ 100.0
	)
	assert_eq(target_of(arena).state.hit_count, 1)
	assert_almost_eq(target_of(arena).state.total_damage, expected, 0.001)


## Wie beim Hauptzauber ist je Wurf nur der erste Einschlag ein Treffer (Boss-Mechaniken je
## Treffer); die weiteren Sprünge der Kette sind Effekt-Treffer.
func test_a_bound_chain_reports_one_hit_per_cast() -> void:
	var arena := _arena_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	var hits: Array[DamageRoll] = []
	arena._caster.hit_registered.connect(
		func(_position: Vector2, roll: DamageRoll, _target_id: int) -> void: hits.append(roll)
	)

	_fire_and_wait(arena, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	run_frames(arena, 5, IDLE_AIM)

	assert_eq(hits.size(), 1)


## Auch das Geschoss hat 60 % und nur eines fliegt; Schwere Glut im Stab wirkt nicht.
func test_a_bound_fireball_deals_sixty_percent_without_the_runes_of_the_staff() -> void:
	var arena := _arena_with(AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_FIREBALL, true)
	var hits: Array[DamageRoll] = []
	arena._caster.hit_registered.connect(
		func(_position: Vector2, roll: DamageRoll, _target_id: int) -> void: hits.append(roll)
	)
	var bound := arena._caster.get_bound()
	bound.fire(target_of(arena).get_hitbox().center)
	arena.run_frame_with_aim(FRAME_S, IDLE_AIM)

	assert_eq(bound._weapon.get_volley().get_flights().size(), 1, "ein Geschoss")
	run_frames(arena, MAX_FRAMES, IDLE_AIM)
	var expected := (
		GameState.get_final_stats().attack_damage.total
		* _bound_config.triggered_damage_percent
		/ 100.0
	)
	assert_eq(hits.size(), 1)
	if not hits.is_empty():
		assert_almost_eq(hits[0].damage, expected, 0.001)


## Ein ausgelöstes Geschoss, das die Arena verlässt, meldet einen Fehlschuss (der Warlock heilt
## sich daran).
func test_a_bound_fireball_that_leaves_the_arena_is_a_miss() -> void:
	var arena := _arena_with(AbilityHit.SOURCE_CHAIN_LIGHTNING, AbilityHit.SOURCE_FIREBALL)
	var misses: Array[Vector2] = []
	arena._caster.missed.connect(func(at: Vector2) -> void: misses.append(at))
	player_of(arena).place_at(target_of(arena).get_hitbox().center + Vector2(-400, 0))

	arena._caster.get_bound().fire(player_of(arena).position + Vector2(-5000, 0))
	run_frames(arena, MAX_FRAMES, IDLE_AIM)

	assert_eq(misses.size(), 1)
	assert_eq(target_of(arena).state.hit_count, 0)
