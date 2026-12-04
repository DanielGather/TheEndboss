extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.3, Etappe 3): Mit der Fertigkeits-Rune Glutgeister im
# Stab greifen die Geister im Boss-Kampf von selbst an; hält der Spieler `fire`, stürzen sie sich
# auf das Ziel am Mauszeiger. Die Figur selbst zaubert nicht. Aderlass kostet je Angriffstakt Leben.

const SPIRITS_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"

var _spirits: EmberSpiritsConfig


func before_all() -> void:
	super.before_all()
	_spirits = load(SPIRITS_PATH) as EmberSpiritsConfig


func before_each() -> void:
	super.before_each()
	var staff := GridItemEntry.create("staff-spirits", "novice_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"staff-spirits": StaffRuneSet.create(AbilityHit.SOURCE_EMBER_SPIRITS)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


## Stellt die Figur in den Umkreis der Geister um das Übungsziel.
func _place_near_target(arena: BossArena) -> Vector2:
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-250, 0))
	return center


func test_the_arena_leads_ember_spirits_with_the_values_of_the_config() -> void:
	var arena := build_arena()
	var caster := arena._caster

	assert_true(caster._spell is EmberSpiritsArenaSpell)
	assert_eq(caster.get_ability_id(), DungeonAbility.Id.EMBER_SPIRITS)
	assert_eq(caster.get_boost().element, Element.Kind.FIRE)
	assert_almost_eq(caster.get_base_cooldown_s(), _spirits.base_cooldown_ms / 1000.0, 0.0001)


func test_the_spirits_attack_on_their_own_and_no_fireball_flies() -> void:
	var arena := build_arena()
	_place_near_target(arena)

	for frame in 10:
		arena.run_frame_with_aim(FRAME_S, Vector2.ZERO)

	assert_eq(target_of(arena).state.hit_count, _spirits.spirit_count, "ein Takt, alle Geister")
	assert_gt(target_of(arena).state.total_damage, 0.0)
	assert_true(weapon_of(arena).get_volley().get_flights().is_empty(), "kein Feuerball")
	assert_eq(arena._caster._spirits_view.get_visible_spirit_count(), _spirits.spirit_count)


func test_holding_fire_commands_the_spirits_to_the_target_at_the_mouse() -> void:
	var arena := build_arena()
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-(_spirits.arena_range_px + 400.0), 0))

	for frame in 3:
		arena.run_frame_with_aim(FRAME_S, center)
	var hits_alone := target_of(arena).state.hit_count
	Input.action_press(&"fire")
	for frame in 3:
		arena.run_frame_with_aim(FRAME_S, center)
	Input.action_release(&"fire")

	assert_eq(hits_alone, 0, "zu weit für den Angriff von selbst")
	assert_eq(
		target_of(arena).state.hit_count, _spirits.spirit_count, "auf Befehl, gleich wie weit"
	)


func test_blood_letting_costs_life_once_per_attack_not_per_strike() -> void:
	var arena := build_arena()
	_place_near_target(arena)
	arena._caster.get_boost().corruption_shape.cast_life_cost_share = 0.01
	arena._hp_regen = 0.0
	var vitals := arena._vitals
	var start_hp := vitals.hp

	# Etwas über 1,2 s: Angriffstakte bei 0 und 1,2 s.
	for frame in 80:
		arena.run_frame_with_aim(FRAME_S, Vector2.ZERO)

	var paid := start_hp - vitals.hp
	assert_almost_eq(paid, 2.0 * 0.01 * vitals.unconverted_max_hp, 0.5)
