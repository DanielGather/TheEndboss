extends DungeonWorldTestCase

# Neu (PRD Kettenblitz 4.1): Die Welt zaubert über den `DungeonSpellcaster`; der Start-Zauber ist
# der der Fertigkeits-Rune im Stab (ohne Stab-Aufbau der Feuerball), und die Kunstwerke hören auf
# seine Treffer und Kills.

const STAFF: String = "staff-chain"


## Ein Spiel mit dem Lehrlingsstab im aktiven Raster und dieser Fertigkeits-Rune darin (ohne Angabe
## der Kettenblitz).
func _start_with_chain_lightning(rune_id: StringName = AbilityHit.SOURCE_CHAIN_LIGHTNING) -> void:
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(rune_id)}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_start_spell_of_a_run_is_the_fireball() -> void:
	var world := build_world()

	assert_true(world._caster.spell is FireballStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_FIREBALL)
	assert_null(world._caster.get_fx(), "der Feuerball zeigt sich selbst")


# PRD Kettenblitz/Pulsschlag 5.1, Etappe 3: Mit der Rune im Stab fliegt kein Feuerball; der Blitz
# trifft den Gegner in Reichweite.
func test_with_the_chain_lightning_rune_the_run_strikes_with_lightning() -> void:
	_start_with_chain_lightning()
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(250, 0))
	enemy.hp = 1000000.0

	for frame in 120:
		world.run_frame(FRAME_S)
		if enemy.hp < 1000000.0:
			break

	assert_true(world._caster.spell is ChainLightningStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	assert_lt(enemy.hp, 1000000.0, "der Blitz hat getroffen")
	assert_true(world._caster._view.get_shots().get_flights().is_empty(), "kein Feuerball")
	# Etappe 6: Der Blitz ist zu sehen, von der Stabspitze zum Gegner.
	var fx := world._caster.get_fx() as ChainLightningFx
	assert_eq(fx.get_active_count(), 1)
	var link := fx.get_bolts()[0].get_link(0)
	assert_eq(link.to, enemy.position)
	assert_true(link.has_impact)


# PRD Kettenblitz/Pulsschlag 5.2, Etappe 4: Mit der Rune Pulsschlag fliegt kein Feuerball; der Puls
# trifft den Gegner neben der Figur, und seine Kills zählen für ihn.
func test_with_the_pulse_rune_the_run_pulses_around_the_figure() -> void:
	_start_with_chain_lightning(AbilityHit.SOURCE_PULSE)
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(90, 0))
	enemy.hp = 1000000.0

	for frame in 120:
		world.run_frame(FRAME_S)
		if enemy.hp < 1000000.0:
			break

	assert_true(world._caster.spell is PulseStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_PULSE)
	assert_lt(enemy.hp, 1000000.0, "der Puls hat getroffen")
	assert_true(world._caster._view.get_shots().get_flights().is_empty(), "kein Feuerball")
	# Etappe 6: Der Puls ist zu sehen, als Welle um die Figur mit dem Radius des Pulses; die
	# Brandspur liegt unter den Gegnern.
	var fx := world._caster.get_fx() as PulseFx
	var pulse := (world._caster.spell as PulseStartSpell).get_last_pulse()
	assert_eq(fx.get_active_count(), 1)
	assert_eq(fx.get_waves()[0].get_center(), pulse.center)
	assert_eq(fx.get_waves()[0].get_radius(), pulse.radius)
	assert_false(fx.get_ground().z_as_relative)


# Die Karte „Weite Flammen“ (Fläche/Aura) gilt für den Pulsschlag: Sein Radius wächst um ihren
# Zuschlag (über den echten Weg: Tags des Start-Zaubers, Effekte des Laufs, Werte des Zaubers).
func test_wide_flames_widen_the_pulse_of_a_run() -> void:
	_start_with_chain_lightning(AbilityHit.SOURCE_PULSE)
	var world := build_world()
	var before := world._compute_spell_stats().area_factor
	var wide_flames: AbilityUpgradeOption = null
	for option in game_content.dungeon.abilities.upgrades:
		if option.id == "wide_flames":
			wide_flames = option

	world._run.get_leveling().get_upgrades().apply(wide_flames)

	var percent := (wide_flames.effect as AreaBonusEffect).percent
	assert_almost_eq(world._compute_spell_stats().area_factor, before + percent / 100.0, 0.0001)


# PRD Kettenblitz/Pulsschlag, Etappe 5: Die Fähigkeiten-Leiste des Laufs zeigt den Start-Zauber mit
# seinen Werten statt des Feuerballs (Pulsschlag: Radius aus der Config mal Wirkungsbereich;
# Kettenblitz: Reichweite und Sprünge).
func test_the_ability_list_shows_the_start_spell() -> void:
	_start_with_chain_lightning(AbilityHit.SOURCE_PULSE)
	var pulse_world := build_world()
	var pulse_info := pulse_world._build_ability_infos()[0]
	var pulse_config := game_content.dungeon.abilities.pulse
	assert_eq(pulse_info.ability_id, DungeonAbility.Id.PULSE)
	assert_almost_eq(
		pulse_info.radius_px,
		pulse_config.base_radius_px * pulse_world._compute_spell_stats().area_factor,
		0.001
	)
	assert_eq(pulse_info.projectile_count, 0)

	_start_with_chain_lightning()
	var chain_info := build_world()._build_ability_infos()[0]
	assert_eq(chain_info.ability_id, DungeonAbility.Id.CHAIN_LIGHTNING)
	assert_eq(chain_info.jump_count, game_content.dungeon.abilities.chain_lightning.jump_count)
	assert_gt(chain_info.range_px, 0.0)
	assert_eq(chain_info.projectile_count, 0)


# PRD Kettenblitz/Pulsschlag 6, Etappe 8: Mit Verweilen im Stab bleibt der Puls als Boden liegen;
# die Welt lässt ihn laufen und zeigt ihn.
func test_with_lingering_the_pulse_leaves_ground_that_burns_down() -> void:
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"lingering", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_PULSE, supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(90, 0))
	enemy.hp = 1000000.0
	var spell := world._caster.spell as PulseStartSpell

	for frame in 120:
		world.run_frame(FRAME_S)
		if not spell.get_ground().is_empty():
			break
	for frame in 10:
		world.run_frame(FRAME_S)

	assert_false(spell.get_ground().is_empty(), "der Puls liegt als Boden")
	var ground := spell.get_ground()[0]
	assert_lt(ground.remaining_ms, ground.duration_ms, "die Welt lässt ihn brennen")
	assert_eq(world._caster._ground_view.get_shown_count(), spell.get_ground().size())
