extends ArenaCombatTestCase
# PRD Kettenblitz/Pulsschlag 4.2, Etappe 1: Das Zaubern der Figur sitzt im `PlayerSpellcaster`,
# nicht mehr in der Arena. Reiner Umbau: Werte aus den Endwerten (Regel 9), Abklingzeit der Waffe,
# Treffer per Signal weitergereicht.

const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const PULSE_PATH: String = "res://src/config/dungeon/pulse_config.tres"


func _caster_of(arena: BossArena) -> PlayerSpellcaster:
	return arena._caster


func test_the_arena_casts_through_a_spellcaster_in_the_world() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)

	assert_not_null(caster)
	assert_same(caster.get_parent(), weapon_of(arena).get_parent())


func test_the_stats_come_from_the_final_stats() -> void:
	var arena := build_arena()
	var final_stats := GameState.get_final_stats()

	var stats := _caster_of(arena).get_stats()

	assert_eq(stats.damage, final_stats.attack_damage.total)
	assert_eq(stats.crit_chance, final_stats.crit_chance.total)
	assert_eq(stats.crit_damage, final_stats.crit_damage.total)
	assert_eq(stats.cooldown_reduction, final_stats.cooldown_reduction.total)


func test_a_cast_starts_the_cooldown_of_the_weapon() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)
	assert_true(caster.can_cast())

	caster.try_cast_at(Vector2(1500.0, 500.0))

	assert_false(caster.can_cast())
	assert_same(caster.get_cooldown(), weapon_of(arena).get_cooldown())
	var reduction := GameState.get_final_stats().cooldown_reduction.total
	var expected := weapon_of(arena).get_cooldown_duration_ms(reduction)
	assert_almost_eq(caster.get_cooldown_duration_ms(), expected, 0.001)


func test_the_base_cooldown_is_the_one_of_the_fireball() -> void:
	var arena := build_arena()

	var base_s := weapon_of(arena).fireball_config.base_cooldown_s
	assert_eq(_caster_of(arena).get_base_cooldown_s(), base_s)


func test_hits_and_misses_of_the_weapon_are_passed_on() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)
	watch_signals(caster)
	var roll := DamageRoll.create(10.0, false)

	weapon_of(arena).hit_registered.emit(Vector2(1.0, 2.0), roll, 0)
	weapon_of(arena).effect_hit_registered.emit(Vector2(1.0, 2.0), roll, 0.5, 0)
	weapon_of(arena).fireball_missed.emit(Vector2(3.0, 4.0))

	assert_signal_emitted_with_parameters(caster, "hit_registered", [Vector2(1.0, 2.0), roll, 0])
	assert_signal_emitted_with_parameters(
		caster, "effect_hit_registered", [Vector2(1.0, 2.0), roll, 0.5, 0]
	)
	assert_signal_emitted_with_parameters(caster, "missed", [Vector2(3.0, 4.0)])


func test_a_shortened_cooldown_shortens_the_weapon() -> void:
	var arena := build_arena()
	var caster := _caster_of(arena)
	weapon_of(arena).get_cooldown().start_ms(1000.0)

	caster.shorten_cooldown(150.0)

	assert_eq(weapon_of(arena).get_cooldown().get_remaining_ms(), 850.0)


# PRD Kettenblitz/Pulsschlag 5.1, Etappe 3: Mit dem Kettenblitz trifft ein freigegebener Wurf im
# nächsten Frame mit dessen Zielen. Der erste Einschlag ist ein Treffer, die erneuten Einschläge im
# selben Ziel kommen als Effekt-Treffer; einen Fehlschuss (Heilung des Warlocks) gibt es nie.
func test_a_chain_lightning_strikes_in_the_next_frame_and_never_misses() -> void:
	var arena := build_arena()
	var config := load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig
	var spell := ChainLightningArenaSpell.create(
		config, BossFireballBoost.from_effects([], null, 0.0, Element.Kind.LIGHTNING)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())
	watch_signals(caster)
	var muzzle := player_of(arena).get_muzzle_position()
	var boss := CombatTarget.create(
		3, CircleHitbox.create(muzzle + Vector2(300.0, 0.0), 30.0), CombatTarget.Kind.BOSS
	)

	caster.launch_at(muzzle + Vector2(600.0, 0.0))
	assert_signal_not_emitted(caster, "hit_registered")
	caster.advance(16.0, Rect2(-5000.0, -5000.0, 10000.0, 10000.0), [boss])

	assert_signal_emit_count(caster, "hit_registered", 1)
	assert_signal_emit_count(caster, "effect_hit_registered", config.jump_count)
	assert_signal_not_emitted(caster, "missed")
	assert_eq(caster.get_boost().element, Element.Kind.LIGHTNING)


# Mit der Rune im Stab zaubert die Arena den Kettenblitz: Er trifft das Übungsziel, ohne dass ein
# Feuerball fliegt, und schockt (Element Blitz).
func test_with_the_chain_lightning_rune_the_arena_strikes_the_target() -> void:
	_start_with_chain_lightning()
	var arena := build_arena()
	var aim := target_of(arena).get_hitbox().center

	Input.action_press(&"fire")
	for frame in 60:
		arena.run_frame_with_aim(FRAME_S, aim)
		if target_of(arena).state.hit_count > 0:
			break
	Input.action_release(&"fire")

	assert_true(_caster_of(arena)._spell is ChainLightningArenaSpell)
	assert_gt(target_of(arena).state.hit_count, 0)
	assert_eq(target_of(arena).state.miss_count, 0)
	assert_true(weapon_of(arena).get_projectiles().is_empty())
	assert_eq(_caster_of(arena).get_boost().element, Element.Kind.LIGHTNING)


# Kills je Zauber (PRD Kettenblitz/Pulsschlag F1): Die besiegten Ziele eines Boss-Kampfs zählen für
# den Start-Zauber, auch ohne seinen Talentbaum, nicht mehr fest für den Feuerball.
func test_the_kills_of_a_fight_count_for_the_chain_lightning() -> void:
	_start_with_chain_lightning()

	BossRunBooking.book("warlock", true, 10.0, 1000, 2, 1)

	assert_eq(GameState.get_mastery_progress(AbilityHit.SOURCE_CHAIN_LIGHTNING).total_kills, 2)
	assert_eq(GameState.get_mastery_progress(AbilityHit.SOURCE_FIREBALL).total_kills, 0)


# PRD Kettenblitz/Pulsschlag 5.2, Etappe 4: Der Pulsschlag trifft im nächsten Frame jedes Ziel, das
# in den Kreis um die Mitte der Figur ragt (nicht um die Stabspitze, der Zielpunkt zählt nicht);
# jeder Einschlag ist ein Treffer, einen Fehlschuss gibt es nie.
func test_a_pulse_strikes_around_the_figure_in_the_next_frame() -> void:
	var arena := build_arena()
	var config := load(PULSE_PATH) as PulseConfig
	var spell := PulseArenaSpell.create(
		config, BossFireballBoost.from_effects([], null, 0.0, Element.Kind.FIRE)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())
	watch_signals(caster)
	var body := player_of(arena).position
	var reaching := CombatTarget.create(
		3,
		CircleHitbox.create(body + Vector2(0.0, -config.base_radius_px - 10.0), 20.0),
		CombatTarget.Kind.BOSS
	)
	var beside_the_aim := CombatTarget.create(
		4,
		CircleHitbox.create(body + Vector2(config.base_radius_px + 100.0, 0.0), 20.0),
		CombatTarget.Kind.ADD
	)

	caster.launch_at(body + Vector2(config.base_radius_px + 100.0, 0.0))
	assert_signal_not_emitted(caster, "hit_registered")
	caster.advance(16.0, Rect2(-5000.0, -5000.0, 10000.0, 10000.0), [reaching, beside_the_aim])

	assert_signal_emit_count(caster, "hit_registered", 1)
	assert_eq(get_signal_parameters(caster, "hit_registered")[2], 3)
	assert_signal_not_emitted(caster, "effect_hit_registered")
	assert_signal_not_emitted(caster, "missed")
	assert_eq(caster.get_boost().element, Element.Kind.FIRE)


# Mit der Rune Pulsschlag im Stab zaubert die Arena den Pulsschlag, und die Kills zählen für ihn.
func test_with_the_pulse_rune_the_arena_casts_the_pulse_and_counts_its_kills() -> void:
	_start_with_chain_lightning(AbilityHit.SOURCE_PULSE)
	var arena := build_arena()

	assert_true(_caster_of(arena)._spell is PulseArenaSpell)
	BossRunBooking.book("warlock", true, 10.0, 1000, 2, 1)
	assert_eq(GameState.get_mastery_progress(AbilityHit.SOURCE_PULSE).total_kills, 2)


# PRD Kettenblitz/Pulsschlag 4.2, Etappe 5: Der Platz `fire` der Fähigkeitenleiste zeigt das Bild
# des Start-Zaubers aus der `AbilityBarConfig`, ohne Rune im Stab das des Feuerballs.
func test_the_fire_slot_shows_the_picture_of_the_start_spell() -> void:
	var fireball_arena := build_arena()
	var fireball_slot := (fireball_arena.get_node("%AbilityBar") as AbilityBar).find_slot(
		AbilityBarSlotDef.Ability.START_SPELL
	)
	assert_eq(fireball_slot.get_icon(), fireball_slot.get_slot_def().icon)

	_start_with_chain_lightning(AbilityHit.SOURCE_PULSE)
	var arena := build_arena()
	arena.run_frame_with_aim(FRAME_S, Vector2.ZERO)

	var bar := arena.get_node("%AbilityBar") as AbilityBar
	var slot := bar.find_slot(AbilityBarSlotDef.Ability.START_SPELL)
	assert_eq(_caster_of(arena).get_ability_id(), DungeonAbility.Id.PULSE)
	assert_not_null(slot.get_icon())
	assert_eq(slot.get_icon(), bar.config.start_spell_icons[DungeonAbility.Id.PULSE])


## Ein Spiel mit dem Lehrlingsstab im aktiven Raster und dieser Fertigkeits-Rune darin (ohne Angabe
## der Kettenblitz).
func _start_with_chain_lightning(rune_id: StringName = AbilityHit.SOURCE_CHAIN_LIGHTNING) -> void:
	var staff := GridItemEntry.create("staff-chain", "novice_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {"staff-chain": StaffRuneSet.create(rune_id)}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


# PRD Kettenblitz/Pulsschlag 7, Etappe 6: Der Wurf ist auch in der Arena zu sehen. Ein Kettenblitz
# ins Leere zuckt von der Stabspitze zum Zielpunkt; ein Puls ohne Ziel im Kreis zeigt trotzdem
# seine Welle um die Figur, mit dem Radius des Zaubers.
func test_a_chain_lightning_into_the_void_is_shown_up_to_the_aim_point() -> void:
	var arena := build_arena()
	var config := load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig
	var spell := ChainLightningArenaSpell.create(
		config, BossFireballBoost.from_effects([], null, 0.0, Element.Kind.LIGHTNING)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())
	var muzzle := player_of(arena).get_muzzle_position()
	var aim := muzzle + Vector2(400.0, 0.0)

	caster.launch_at(aim)
	caster.advance(16.0, Rect2(-5000.0, -5000.0, 10000.0, 10000.0), [])

	var fx := caster.get_fx() as ChainLightningFx
	assert_eq(fx.get_active_count(), 1)
	assert_eq(fx.z_index, config.look.arena_z_index, "über dem Boss, der später in die Welt kommt")
	var link := fx.get_bolts()[0].get_link(0)
	assert_eq(link.from, muzzle)
	assert_eq(link.to, aim)
	assert_false(link.has_impact)


func test_a_pulse_without_targets_shows_its_wave_with_the_radius_of_the_spell() -> void:
	var arena := build_arena()
	var config := load(PULSE_PATH) as PulseConfig
	var spell := PulseArenaSpell.create(
		config, BossFireballBoost.from_effects([], null, 0.0, Element.Kind.FIRE)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())

	caster.launch_at(player_of(arena).position + Vector2(500.0, 0.0))
	caster.advance(16.0, Rect2(-5000.0, -5000.0, 10000.0, 10000.0), [])

	var fx := caster.get_fx() as PulseFx
	assert_eq(fx.get_active_count(), 1)
	assert_eq(fx.z_index, config.look.arena_z_index)
	assert_eq(fx.get_waves()[0].get_center(), player_of(arena).position)
	assert_eq(fx.get_waves()[0].get_radius(), spell.get_radius())


func test_the_fireball_has_no_start_spell_fx() -> void:
	var arena := build_arena()

	assert_null(_caster_of(arena).get_fx())


# PRD Kettenblitz/Pulsschlag 6, Etappe 9: Die Tausch-Runen rechnen mit den Endwerten (Blutmagie mit
# dem maximalen Leben), ein Wurf im Stillstand verliert mit Sturmschritt Schaden, und Lebensquell
# halbiert die Heilung der Regeneration.
func test_the_trade_runes_use_the_final_stats_and_the_standing_of_the_figure() -> void:
	var arena := build_arena()
	var runes := GameState.game_content.runes
	var effects: Array[AbilityUpgradeEffect] = [
		runes.get_support_rune(&"blood_magic").get_effect(3),
		runes.get_support_rune(&"storm_step").get_effect(1),
		runes.get_support_rune(&"life_spring").get_effect(1),
	]
	var spell := PulseArenaSpell.create(
		load(PULSE_PATH) as PulseConfig,
		BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.FIRE)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	var final_stats := GameState.get_final_stats()
	caster.refresh_stats(final_stats)
	var speed_steps := (
		maxf(
			0.0,
			(
				final_stats.move_speed.total
				- GameState.game_content.character_config.move_speed.default_value
			)
		)
		/ 10.0
	)
	var expected := (
		(
			final_stats.attack_damage.total * 0.6
			+ final_stats.max_hp.total * 0.04
			+ final_stats.hp_regen.total
		)
		* (1.0 + speed_steps / 100.0)
	)
	assert_almost_eq(caster.get_stats().damage, expected, 0.0001)
	assert_eq(caster.get_regen_heal_factor(), 0.5)

	var play_rect := Rect2(-5000.0, -5000.0, 10000.0, 10000.0)
	var no_targets: Array[CombatTarget] = []
	caster.advance(16.0, play_rect, no_targets)
	caster.advance(16.0, play_rect, no_targets)
	caster.launch_at(player_of(arena).position + Vector2(100.0, 0.0))
	assert_almost_eq(caster._pending_strikes[0].stats.damage, expected * 0.8, 0.0001, "im Stand")
	player_of(arena).position += Vector2(5.0, 0.0)
	caster.advance(16.0, play_rect, no_targets)
	caster.launch_at(player_of(arena).position + Vector2(100.0, 0.0))
	assert_almost_eq(caster._pending_strikes[0].stats.damage, expected, 0.0001, "in Bewegung")


# PRD Kettenblitz/Pulsschlag 6, Etappe 8: Mit Verweilen gibt der Zaubernde die Takte des liegenden
# Bodens an die Arena zurück (sie laufen dort wie Brand-Takte) und zeigt den Boden in Arena-Tiefe.
func test_the_ground_of_lingering_comes_back_as_ticks_and_is_shown() -> void:
	var arena := build_arena()
	var config := load(PULSE_PATH) as PulseConfig
	var lingering := GameState.game_content.runes.get_support_rune(&"lingering").get_effect(1)
	var effects: Array[AbilityUpgradeEffect] = [lingering]
	var spell := PulseArenaSpell.create(
		config, BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.FIRE)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	add_child_autofree(caster)
	caster.refresh_stats(GameState.get_final_stats())
	var boss := CombatTarget.create(
		3,
		CircleHitbox.create(player_of(arena).position + Vector2(60.0, 0.0), 30.0),
		CombatTarget.Kind.BOSS
	)
	var targets: Array[CombatTarget] = [boss]
	var play_rect := Rect2(-5000.0, -5000.0, 10000.0, 10000.0)

	caster.launch_at(player_of(arena).position + Vector2(100.0, 0.0))
	caster.advance(16.0, play_rect, targets)
	var ticks: Array[BossConditions.BurnTick] = []
	for frame in 40:
		ticks.append_array(caster.advance(16.0, play_rect, targets))

	assert_eq(spell.get_ground().size(), 1)
	assert_false(ticks.is_empty(), "nach einem Takt (500 ms) kommt der Boden zurück")
	assert_eq(ticks[0].target_id, 3)
	assert_eq(caster._ground_view.get_shown_count(), 1)
	assert_eq(caster._ground_view.z_index, spell.get_ground()[0].spec.arena_z_index)


# PRD Kettenblitz/Pulsschlag 6, Etappe 9: Lebensquell im Stab halbiert die Heilung der
# Regeneration im Boss-Kampf (die Arena fragt den Zaubernden).
func test_with_life_spring_in_the_staff_the_regeneration_heals_half() -> void:
	use_base_stats({Stats.StatKey.HP_REGEN: 10.0})
	var staff := GridItemEntry.create("staff", "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"life_spring", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"staff": StaffRuneSet.create(AbilityHit.SOURCE_PULSE, supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	var effect := (
		game_content.runes.get_support_rune(&"life_spring").get_effect(1)
		as RegenScalingDamageEffect
	)

	var arena := build_arena()

	var regen := GameState.get_final_stats().hp_regen.total
	assert_gt(regen, 0.0)
	assert_lt(effect.regen_heal_factor, 1.0)
	assert_almost_eq(arena._hp_regen, regen * effect.regen_heal_factor, 0.0001)


# PRD Kettenblitz/Pulsschlag 7, Etappe 10: Der Boden von Verweilen liegt im Boss-Kampf direkt über
# dem Boden der Arena, unter der Figur und dem Übungsziel (vorher halbdurchsichtig über der Figur).
func test_the_ground_of_lingering_lies_below_the_figure() -> void:
	var arena := build_arena()
	var config := load(PULSE_PATH) as PulseConfig
	var no_effects: Array[AbilityUpgradeEffect] = []
	var spell := PulseArenaSpell.create(
		config, BossFireballBoost.from_effects(no_effects, null, 0.0, Element.Kind.FIRE)
	)
	var caster := PlayerSpellcaster.create(weapon_of(arena), player_of(arena), spell)
	weapon_of(arena).add_sibling(caster)
	# Die Arena hat ihr Spiegelbild schon mit derselben Waffe verbunden.
	arena._actives.mirror_shot_requested.disconnect(weapon_of(arena).launch_echo)

	caster.attach(null, arena._actives)

	var world := player_of(arena).get_parent()
	assert_same(caster._ground_view.get_parent(), world)
	assert_eq(caster._ground_view.get_index(), 1, "direkt über dem Boden der Arena")
	assert_lt(caster._ground_view.get_index(), player_of(arena).get_index())
	assert_lt(caster._ground_view.get_index(), arena._practice_target.get_index())
