extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.2, Etappe 2): Mit der Fertigkeits-Rune Glutstrahl im
# Stab brennt die Figur im Boss-Kampf einen Strahl zur Maus, solange `fire` gehalten wird. Er trifft
# im Takt, heizt auf, macht die Figur langsamer und geht beim Loslassen aus. Aderlass kostet je Wurf
# (jede volle Sekunde) Leben, nicht je Takt. Werte aus der echten Config.

const BEAM_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"

var _beam: EmberBeamConfig


func before_all() -> void:
	super.before_all()
	_beam = load(BEAM_PATH) as EmberBeamConfig


func before_each() -> void:
	super.before_each()
	var staff := GridItemEntry.create("staff-beam", "novice_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"staff-beam": StaffRuneSet.create(AbilityHit.SOURCE_EMBER_BEAM)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


## Stellt die Figur so nah an das Übungsziel, dass der Strahl es erreicht.
func _place_near_target(arena: BossArena) -> Vector2:
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-250, 0))
	return center


func test_the_arena_burns_an_ember_beam_with_the_values_of_the_config() -> void:
	var arena := build_arena()
	var caster := arena._caster

	assert_true(caster._spell is EmberBeamArenaSpell)
	assert_eq(caster.get_ability_id(), DungeonAbility.Id.EMBER_BEAM)
	assert_eq(caster.get_boost().element, Element.Kind.FIRE)
	assert_almost_eq(caster.get_base_cooldown_s(), _beam.base_cooldown_ms / 1000.0, 0.0001)


func test_holding_fire_burns_the_target_slows_the_figure_and_letting_go_ends_it() -> void:
	var arena := build_arena()
	var aim := _place_near_target(arena)

	Input.action_press(&"fire")
	for frame in 40:
		arena.run_frame_with_aim(FRAME_S, aim)
	var hits_while_held := target_of(arena).state.hit_count
	var damage_while_held := target_of(arena).state.total_damage
	var speed_while_held := player_of(arena).channel_speed_factor
	var beam_shown := arena._caster._beam_view.is_showing()
	Input.action_release(&"fire")
	for frame in 3:
		arena.run_frame_with_aim(FRAME_S, aim)

	assert_gt(damage_while_held, 0.0, "der Strahl hat getroffen")
	# 40 Bilder = 640 ms: der erste Takt sofort, dann alle 150 ms.
	assert_eq(hits_while_held, 1 + int(floor(39 * FRAME_S * 1000.0 / _beam.base_cooldown_ms)))
	assert_almost_eq(speed_while_held, _beam.get_move_speed_factor(), 0.0001)
	assert_true(beam_shown)
	assert_eq(player_of(arena).channel_speed_factor, 1.0, "losgelassen: wieder schnell")
	assert_false((arena._caster._spell as EmberBeamArenaSpell).is_burning())
	assert_false(arena._caster._beam_view.is_showing())
	assert_true(weapon_of(arena).get_volley().get_flights().is_empty(), "kein Feuerball")


func test_blood_letting_costs_life_once_per_second_not_per_tick() -> void:
	var arena := build_arena()
	var aim := _place_near_target(arena)
	arena._caster.get_boost().corruption_shape.cast_life_cost_share = 0.01
	arena._hp_regen = 0.0
	var vitals := arena._vitals
	var start_hp := vitals.hp

	Input.action_press(&"fire")
	# Etwas über 2 s: Würfe beim Anbrennen, nach 1 s und nach 2 s.
	for frame in 135:
		arena.run_frame_with_aim(FRAME_S, aim)
	Input.action_release(&"fire")

	var paid := start_hp - vitals.hp
	assert_almost_eq(paid, 3.0 * 0.01 * vitals.unconverted_max_hp, 0.5)
