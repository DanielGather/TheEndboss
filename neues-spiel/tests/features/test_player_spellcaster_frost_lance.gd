extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.1, Etappe 1): Mit der Fertigkeits-Rune Frostlanze im
# Stab wirft die Figur im Boss-Kampf Frostlanzen. Sie fliegen mit der Waffe des Feuerballs (gleiche
# Geschoss-Runen, gleiche Fehlschüsse: Verlässt eine Lanze die Arena, ohne zu treffen, heilt sie den
# Warlock wie ein Feuerball), aber langsamer, stärker, mit Durchschlag und als Frost. Werte aus der
# echten Config.

const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID

var _lance: FrostLanceConfig


func before_all() -> void:
	super.before_all()
	_lance = load(LANCE_PATH) as FrostLanceConfig


func before_each() -> void:
	super.before_each()
	var staff := GridItemEntry.create("staff-lance", "novice_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"staff-lance": StaffRuneSet.create(AbilityHit.SOURCE_FROST_LANCE)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_arena_throws_frost_lances_with_the_values_of_the_config() -> void:
	var arena := build_arena()
	var caster := arena._caster

	assert_true(caster._spell is FrostLanceArenaSpell)
	assert_eq(caster.get_ability_id(), DungeonAbility.Id.FROST_LANCE)
	var boost := caster.get_boost()
	assert_eq(boost.element, Element.Kind.FROST)
	assert_almost_eq(boost.damage_factor, _lance.base_damage_factor, 0.0001)
	assert_eq(boost.pierce_hits, _lance.pierce_count)
	assert_eq(boost.chill_factor, _lance.chill_factor)
	assert_almost_eq(boost.shatter_share, _lance.shatter_damage_percent / 100.0, 0.0001)
	assert_eq(boost.shatter_radius_px, _lance.shatter_radius_px)
	assert_almost_eq(caster.get_base_cooldown_s(), _lance.base_cooldown_ms / 1000.0, 0.0001)
	var volley := weapon_of(arena).get_volley()
	assert_same(volley.boost, boost)
	assert_eq(volley.config.projectile_speed, _lance.projectile_speed_px)
	assert_eq(volley.config.hit_radius, weapon_of(arena).fireball_config.hit_radius)


func test_a_lance_flies_slowly_looks_like_frost_and_hits_the_target() -> void:
	var arena := build_arena()
	var aim := target_of(arena).get_hitbox().center

	Input.action_press(&"fire")
	for frame in 120:
		arena.run_frame_with_aim(FRAME_S, aim)
		if target_of(arena).state.hit_count > 0:
			break
		var flights := weapon_of(arena).get_volley().get_flights()
		if not flights.is_empty():
			assert_almost_eq(flights[0].velocity.length(), _lance.projectile_speed_px, 0.01)
			assert_eq(weapon_of(arena).get_element_of(flights[0]), Element.Kind.FROST)
	Input.action_release(&"fire")

	assert_gt(target_of(arena).state.hit_count, 0)
	var frost := arena._conditions.get_conditions().get_target(BOSS).frost
	assert_gt(frost.frost + (100.0 if frost.is_brittle() else 0.0), 0.0, "Frostleiste gefüllt")


func test_a_lance_that_leaves_the_arena_is_a_miss_like_a_fireball() -> void:
	var arena := build_arena()
	watch_signals(arena._caster)
	var player := player_of(arena).position
	var away := player - (target_of(arena).get_hitbox().center - player).normalized() * 3000.0

	Input.action_press(&"fire")
	for frame in 300:
		arena.run_frame_with_aim(FRAME_S, away)
		if get_signal_emit_count(arena._caster, "missed") > 0:
			break
	Input.action_release(&"fire")

	assert_signal_emitted(arena._caster, "missed")


func test_a_direct_hit_on_the_brittle_target_shatters() -> void:
	var arena := build_arena()
	var target := target_of(arena)
	var targets: Array[CombatTarget] = [
		CombatTarget.create(BOSS, target.get_hitbox(), CombatTarget.Kind.BOSS)
	]
	arena._conditions.register_hit(BOSS, DamageRoll.create(target.config.max_hp, false), false)
	assert_true(arena._conditions.get_conditions().get_target(BOSS).frost.is_brittle())

	arena._caster.hit_registered.emit(
		target.get_hitbox().center, DamageRoll.create(100.0, false), BOSS
	)

	var ticks := arena._conditions.advance(16.0, targets)
	assert_eq(ticks.size(), 1, "eine Scherbe am Ziel")


# Der ganze Weg in der Arena: Eine echte Lanze trifft das spröde Übungsziel, im nächsten Bild kommt
# die Scherbe dazu: 60 % des Treffers, der wie der Treffer den Faktor von Spröde trägt.
func test_a_real_lance_on_the_brittle_target_adds_a_shard_of_its_hit() -> void:
	var arena := build_arena()
	var target := target_of(arena)
	arena._conditions.register_hit(BOSS, DamageRoll.create(target.config.max_hp, false), false)
	arena.run_frame_with_aim(FRAME_S, target.get_hitbox().center)
	assert_true(arena._conditions.get_conditions().get_target(BOSS).frost.is_brittle())

	Input.action_press(&"fire")
	for frame in 120:
		arena.run_frame_with_aim(FRAME_S, target.get_hitbox().center)
		if target.state.hit_count > 0:
			break
	Input.action_release(&"fire")
	var hit_damage := target.state.last_damage
	for frame in 5:
		arena.run_frame_with_aim(FRAME_S, target.get_hitbox().center)

	assert_eq(target.state.hit_count, 1)
	var shard := hit_damage * _lance.shatter_damage_percent / 100.0
	assert_almost_eq(target.state.total_damage, hit_damage + shard, 0.01)


# Projektil-Runen im Stab wirken auf die Lanze: Durchbohren kommt zu ihrem eigenen Durchschlag.
func test_a_pierce_rune_in_the_staff_adds_to_the_pierce_of_the_lance() -> void:
	var staff := GridItemEntry.create("staff-lance", "novice_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"staff-lance": StaffRuneSet.create(AbilityHit.SOURCE_FROST_LANCE, supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)

	var boost := build_arena()._caster.get_boost()

	assert_gt(boost.pierce_hits, _lance.pierce_count, "Durchbohren dazu")
