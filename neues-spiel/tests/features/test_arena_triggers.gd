extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.3, 5.4, Etappe 11): Im Boss-Kampf zünden die
# Auslöser-Runen den gebundenen Zauber, höchstens so oft, wie die Sperrzeit erlaubt; nur der
# Hauptzauber löst aus. Ein Kill ist ein getroffener Diener, der im nächsten Bild fehlt; der Boss
# und andere Ziele (Käfig, Siegel, …) zählen nie. Widerhall und Nova treffen im nächsten Bild als
# Effekt-Treffer.

const STAFF: String = "staff-triggers"
const MAX_FRAMES: int = 400
const ADD_ID: int = 77
const IDLE_AIM: Vector2 = Vector2(100.0, 902.0)


## Ein Boss-Stab mit `main` als Hauptzauber, dem Pulsschlag gebunden, der Auslöser-Rune
## `trigger_id` und `support_id` (leer: keiner) im ersten Platz.
func _arena_with(
	trigger_id: StringName,
	main: StringName = AbilityHit.SOURCE_FIREBALL,
	support_id: StringName = &""
) -> BossArena:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {}
	if not support_id.is_empty():
		supports[0] = SocketedRune.create(support_id, 1)
	var rune_set := StaffRuneSet.create(main, supports).with_bound_skill(AbilityHit.SOURCE_PULSE)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set.with_trigger(trigger_id, 1)}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	var arena := build_arena()
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-140, 0))
	return arena


func _pending_of(arena: BossArena) -> int:
	return arena._caster.get_bound()._pending.size()


func _targets(arena: BossArena, with_add: bool) -> Array[CombatTarget]:
	var center := target_of(arena).get_hitbox().center
	var targets: Array[CombatTarget] = [
		CombatTarget.create(
			BossArena.PRACTICE_TARGET_ID, CircleHitbox.create(center, 40.0), CombatTarget.Kind.BOSS
		)
	]
	if with_add:
		targets.append(
			CombatTarget.create(
				ADD_ID, CircleHitbox.create(center + Vector2(0, 60), 20.0), CombatTarget.Kind.ADD
			)
		)
	return targets


func test_twenty_crits_at_once_fire_the_bound_spell_once() -> void:
	var arena := _arena_with(&"trigger_crit")
	var caster: PlayerSpellcaster = arena._caster

	for _crit in 20:
		caster.hit_registered.emit(Vector2(500, 500), DamageRoll.create(10.0, true), 0)

	assert_eq(_pending_of(arena), 1, "Sperrzeit: einmal")
	assert_eq(arena._caster.get_bound()._pending[0], Vector2(500, 500), "am Treffer")


func test_crits_of_the_bound_spell_do_not_fire_it() -> void:
	var arena := _arena_with(&"trigger_crit")
	var bound := arena._caster.get_bound()

	bound._begin_report()
	arena._caster.hit_registered.emit(Vector2(500, 500), DamageRoll.create(10.0, true), 0)
	bound._end_report()

	assert_eq(_pending_of(arena), 0)


func test_an_add_hit_by_the_main_spell_that_is_gone_next_frame_fires_the_kill_trigger() -> void:
	var arena := _arena_with(&"trigger_kill")
	var triggers: ArenaTriggers = arena._caster._triggers
	var player := player_of(arena).position
	triggers.advance(16.0, _targets(arena, true), player, null)
	arena._caster.hit_registered.emit(Vector2(1, 2), DamageRoll.create(10.0, false), ADD_ID)
	arena._caster.hit_registered.emit(
		Vector2(3, 4), DamageRoll.create(10.0, false), BossArena.PRACTICE_TARGET_ID
	)

	triggers.advance(16.0, _targets(arena, false), player, null)

	assert_eq(_pending_of(arena), 1, "der Diener ist tot, der Boss zählt nie")


func test_an_add_that_is_still_there_or_hit_by_the_bound_spell_is_no_kill() -> void:
	var arena := _arena_with(&"trigger_kill")
	var triggers: ArenaTriggers = arena._caster._triggers
	var bound := arena._caster.get_bound()
	var player := player_of(arena).position
	triggers.advance(16.0, _targets(arena, true), player, null)
	arena._caster.hit_registered.emit(Vector2(1, 2), DamageRoll.create(10.0, false), ADD_ID)
	triggers.advance(16.0, _targets(arena, true), player, null)
	bound._begin_report()
	arena._caster.hit_registered.emit(Vector2(1, 2), DamageRoll.create(10.0, false), ADD_ID)
	bound._end_report()

	triggers.advance(16.0, _targets(arena, false), player, null)

	assert_eq(_pending_of(arena), 0)


# Entscheidung des Koordinators (Risiko aus Etappe 11): Im Boss-Kampf zählen für den Todes-Auslöser
# und den Todesfunken nur Diener, keine Käfige, Siegel, Kristalle oder Anker.
func test_a_destroyed_cage_or_seal_is_no_kill() -> void:
	var arena := _arena_with(&"trigger_kill", AbilityHit.SOURCE_FIREBALL, &"death_spark")
	var triggers: ArenaTriggers = arena._caster._triggers
	var player := player_of(arena).position
	var center := target_of(arena).get_hitbox().center
	var with_objects := _targets(arena, false)
	with_objects.append(
		CombatTarget.create(
			101, CircleHitbox.create(center + Vector2(0, 60), 20.0), CombatTarget.Kind.CAGE
		)
	)
	with_objects.append(
		CombatTarget.create(
			102, CircleHitbox.create(center + Vector2(0, -60), 20.0), CombatTarget.Kind.SEAL
		)
	)
	triggers.advance(16.0, with_objects, player, null)
	arena._caster.hit_registered.emit(center, DamageRoll.create(10.0, false), 101)
	arena._caster.hit_registered.emit(center, DamageRoll.create(10.0, false), 102)
	watch_signals(arena._caster)

	triggers.advance(16.0, _targets(arena, false), player, null)

	assert_eq(_pending_of(arena), 0, "kein Todes-Auslöser")
	assert_signal_not_emitted(arena._caster, "effect_hit_registered", "keine Nova des Todesfunkens")


func test_a_blink_fires_twice_at_the_nearest_target() -> void:
	var arena := _arena_with(&"trigger_blink", AbilityHit.SOURCE_CHAIN_LIGHTNING)
	var triggers: ArenaTriggers = arena._caster._triggers
	var targets := _targets(arena, false)
	arena._caster.on_blink()
	var interval := game_content.runes.bound_spell.blink_repeat_interval_ms

	triggers.advance(16.0, targets, player_of(arena).position, null)
	triggers.advance(interval, targets, player_of(arena).position, null)

	assert_eq(_pending_of(arena), 2)


func test_damage_to_the_figure_fires_the_pain_trigger() -> void:
	var arena := _arena_with(&"trigger_pain")
	var triggers: ArenaTriggers = arena._caster._triggers
	var vitals: PlayerVitals = arena._vitals
	vitals.take_damage(1.0)

	triggers.advance(16.0, _targets(arena, false), player_of(arena).position, vitals)
	vitals.take_damage(1.0)
	triggers.advance(16.0, _targets(arena, false), player_of(arena).position, vitals)

	assert_eq(_pending_of(arena), 1, "Sperrzeit")


func test_reverb_hits_the_target_again_in_the_next_frame() -> void:
	var arena := _arena_with(&"trigger_pain", AbilityHit.SOURCE_FIREBALL, &"reverb")
	var triggers: ArenaTriggers = arena._caster._triggers
	watch_signals(arena._caster)
	arena._caster.hit_registered.emit(Vector2(5, 5), DamageRoll.create(100.0, true), 0)
	assert_signal_emit_count(arena._caster, "effect_hit_registered", 0)

	triggers.advance(16.0, _targets(arena, false), player_of(arena).position, null)

	assert_signal_emit_count(arena._caster, "effect_hit_registered", 1)
	var params: Array = get_signal_parameters(arena._caster, "effect_hit_registered")
	var roll := params[1] as DamageRoll
	assert_almost_eq(roll.damage, 40.0, 0.0001, "Stufe 1: 40 %")
	assert_false(roll.is_crit)


func test_a_killed_add_sparks_a_nova_on_the_targets_around() -> void:
	var arena := _arena_with(&"trigger_pain", AbilityHit.SOURCE_FIREBALL, &"death_spark")
	var triggers: ArenaTriggers = arena._caster._triggers
	var player := player_of(arena).position
	var center := target_of(arena).get_hitbox().center
	triggers.advance(16.0, _targets(arena, true), player, null)
	arena._caster.hit_registered.emit(
		center + Vector2(0, 60), DamageRoll.create(1.0, false), ADD_ID
	)
	watch_signals(arena._caster)

	triggers.advance(16.0, _targets(arena, false), player, null)

	assert_signal_emit_count(arena._caster, "effect_hit_registered", 1, "die Nova trifft den Boss")


## Echte Würfe über `PlayerSpellcaster.launch_at`: Der 6. Wurf zündet den Takt-Auslöser.
func test_the_sixth_real_cast_fires_the_cadence_trigger() -> void:
	var arena := _arena_with(&"trigger_cadence")
	var center := target_of(arena).get_hitbox().center

	for _cast in 5:
		arena._caster.launch_at(center)
	assert_eq(_pending_of(arena), 0, "fünf Würfe")
	arena._caster.launch_at(center)

	assert_eq(_pending_of(arena), 1, "der sechste")


## Schaden an der echten Figur, ein echtes Bild: Der Schmerz-Auslöser zündet (Sperrzeit läuft).
func test_damage_in_the_fight_fires_the_pain_trigger_in_the_next_frame() -> void:
	var arena := _arena_with(&"trigger_pain")
	var rune: TriggerRuneState = arena._caster._triggers._rune
	run_frames(arena, 1, IDLE_AIM)
	assert_eq(rune._lockout_left_ms, 0.0)

	arena._vitals.take_damage(1.0)
	run_frames(arena, 1, IDLE_AIM)

	assert_gt(rune._lockout_left_ms, 0.0)


## Echte Würfe: Der 10. Feuerball ist überladen (Stufe 1: 250 % Schaden), die übrigen nicht.
func test_the_tenth_real_cast_is_overcharged() -> void:
	use_base_stats({Stats.StatKey.CRIT_CHANCE: 0.0})
	var arena := _arena_with(&"trigger_pain", AbilityHit.SOURCE_FIREBALL, &"overcharge")
	var center := target_of(arena).get_hitbox().center
	var damages: Array[float] = []

	for _cast in 10:
		arena._caster.launch_at(center)
		damages.append(last_launch_damage(arena).damage)

	assert_almost_eq(damages[8], damages[0], 0.0001)
	assert_almost_eq(damages[9], damages[0] * 2.5, 0.0001)


## Ende zu Ende: Der Kettenblitz trifft das Übungsziel mit sicherem Krit, der Krit-Auslöser zündet
## den gebundenen Pulsschlag, der das Ziel neben der Figur trifft (im Boss-Kampf zu sehen).
func test_in_the_fight_a_crit_of_the_main_spell_casts_the_bound_spell() -> void:
	use_base_stats({Stats.StatKey.CRIT_CHANCE: 1.0})
	var arena := _arena_with(&"trigger_crit", AbilityHit.SOURCE_CHAIN_LIGHTNING)
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-60, 0))
	var rune: TriggerRuneState = arena._caster._triggers._rune
	var bound := arena._caster.get_bound()
	var bound_hits: Array[int] = [0]
	arena._caster.hit_registered.connect(
		func(_at: Vector2, _roll: DamageRoll, _target_id: int) -> void:
			if bound.is_reporting():
				bound_hits[0] += 1
	)
	arena._caster.try_cast_at(center)

	var frames := 0
	while rune._lockout_left_ms <= 0.0 and frames < MAX_FRAMES:
		arena.run_frame_with_aim(FRAME_S, IDLE_AIM)
		frames += 1
	run_frames(arena, 5, IDLE_AIM)

	assert_lt(frames, MAX_FRAMES, "der Krit-Auslöser zündet")
	assert_gt(bound_hits[0], 0, "der gebundene Puls trifft das Ziel")


# Etappe 12 (PRD 5.5): Der Lichtfaden beginnt am Auslöser (hier am Ort des Kills), nicht am Ziel,
# auf das der ausgelöste Zauber fliegt; die Fähigkeitsleiste zeigt den gebundenen Zauber und blitzt.
func test_a_kill_trigger_draws_the_thread_from_the_place_of_the_kill() -> void:
	var arena := _arena_with(&"trigger_kill")
	var triggers: ArenaTriggers = arena._caster._triggers
	var player := player_of(arena).position
	triggers.advance(16.0, _targets(arena, true), player, null)
	arena._caster.hit_registered.emit(Vector2(1, 2), DamageRoll.create(10.0, false), ADD_ID)

	triggers.advance(16.0, _targets(arena, false), player, null)

	assert_eq(triggers.fx.count_of(TriggerFxView.Kind.THREAD), 1)
	assert_eq(triggers.fx.get_effect_start(0), Vector2(1, 2))
	assert_eq(triggers.fx.get_effect_end(0), player_of(arena).get_muzzle_position())


func test_the_ability_bar_shows_the_bound_spell_and_flashes_when_it_fires() -> void:
	var arena := _arena_with(&"trigger_crit")
	var bar := arena.get_node("%AbilityBar") as AbilityBar
	var slot := bar.find_slot(AbilityBarSlotDef.Ability.BOUND_SPELL)
	arena._update_ability_bar()
	assert_eq(slot.get_icon(), bar.config.get_spell_icon(DungeonAbility.Id.PULSE))
	assert_false(slot.is_flashing())

	arena._caster.hit_registered.emit(Vector2(500, 500), DamageRoll.create(10.0, true), 0)
	arena._update_ability_bar()

	assert_true(slot.is_flashing())
	assert_true((slot.get_node("%CooldownOverlay") as ColorRect).visible, "Sperrzeit läuft")


func test_reverb_and_overcharge_show_their_effects_in_the_fight() -> void:
	var arena := _arena_with(&"trigger_pain", AbilityHit.SOURCE_FIREBALL, &"reverb")
	var triggers: ArenaTriggers = arena._caster._triggers

	arena._caster.hit_registered.emit(Vector2(5, 5), DamageRoll.create(100.0, true), 0)

	assert_eq(triggers.fx.count_of(TriggerFxView.Kind.REVERB), 1)
	var charged := _arena_with(&"trigger_pain", AbilityHit.SOURCE_FIREBALL, &"overcharge")
	var center := target_of(charged).get_hitbox().center
	for _cast in 10:
		charged._caster.launch_at(center)
	assert_eq(charged._caster._triggers.fx.count_of(TriggerFxView.Kind.OVERCHARGE), 1)
