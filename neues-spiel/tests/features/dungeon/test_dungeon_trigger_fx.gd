extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.5, Etappe 12): Im Dungeon ist ein ausgelöster Zauber zu
# erkennen. Ein Lichtfaden läuft vom Auslöser zur Stabspitze, Widerhall, Nova und Überladung haben
# eigene Effekte; die Leiste unten rechts zeigt den gebundenen Zauber mit der Sperrzeit seiner
# Auslöser-Rune und blitzt, wenn er gezündet wird. Gleicher Aufbau wie test_dungeon_triggers.gd.

const STAFF: String = "staff-trigger-fx"
const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const ENEMY_ID: String = "trigger-target"

var _catalog: RuneCatalog


func before_all() -> void:
	super.before_all()
	_catalog = load(CATALOG_PATH) as RuneCatalog


## Ein Boss-Stab mit dem Feuerball, dem Pulsschlag gebunden und der Auslöser-Rune `trigger_id`
## auf Stufe `level` (leer: keine).
func _world_with_trigger(trigger_id: StringName, level: int = 1) -> DungeonWorld:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {}
	var rune_set := StaffRuneSet.create(AbilityHit.SOURCE_FIREBALL, supports).with_bound_skill(
		AbilityHit.SOURCE_PULSE
	)
	rune_set = rune_set.with_trigger(trigger_id, level)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	return build_world()


func _targets_near(world: DungeonWorld) -> Array[TargetCandidate]:
	var position := world.get_player().position + Vector2(60, 0)
	return [TargetCandidate.create(ENEMY_ID, position, 20.0)] as Array[TargetCandidate]


func _crit_hits(count: int, source: StringName) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for _index in count:
		var hit := AbilityHit.create(ENEMY_ID, 10.0, true)
		hit.source_ability_id = source
		hits.append(hit)
	return hits


func _death(source: StringName) -> EnemyDeath:
	var death := EnemyDeath.new()
	death.position = Vector2(500, 500)
	death.source_ability_id = source
	return death


func _stats_of(world: DungeonWorld) -> EffectiveAbilityStats:
	return world._caster.compute_stats(world._ability_character_stats)


func _stats_with_rune(rune_id: StringName, level: int = 1) -> EffectiveAbilityStats:
	var effects: Array[AbilityUpgradeEffect] = [
		_catalog.get_support_rune(rune_id).get_effect(level)
	]
	return AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		AbilityCharacterStats.from_final_stats(final_stats(), game_content.character_config),
		effects,
		config.upgrade_limits
	)


func _fx_of(world: DungeonWorld) -> TriggerFxView:
	return world._caster._triggers.fx


func test_a_crit_trigger_draws_a_thread_from_the_hit_enemy() -> void:
	var world := _world_with_trigger(&"trigger_crit")
	var targets := _targets_near(world)

	world._caster._triggers.on_main_hits(
		_crit_hits(3, AbilityHit.SOURCE_FIREBALL), targets, _stats_of(world)
	)

	assert_eq(_fx_of(world).count_of(TriggerFxView.Kind.THREAD), 1, "einmal je Sperrzeit")
	assert_eq(_fx_of(world).get_effect_start(0), targets[0].position)
	assert_eq(world._caster.trigger_state.get_fire_count(), 1)


func test_the_dev_button_shows_the_thread_from_the_figure() -> void:
	var world := _world_with_trigger(&"trigger_crit")

	world._caster.get_bound().fire_at_figure()

	assert_eq(_fx_of(world).count_of(TriggerFxView.Kind.THREAD), 1)
	assert_eq(_fx_of(world).get_effect_start(0), world.get_player().position)


func test_reverb_nova_and_overcharge_show_their_effects() -> void:
	var world := build_world()
	var triggers := world._caster._triggers
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create(ENEMY_ID, Vector2(500, 520), 20.0)
	]
	triggers.on_main_hits(
		_crit_hits(1, AbilityHit.SOURCE_FIREBALL), targets, _stats_with_rune(&"reverb")
	)
	assert_eq(_fx_of(world).count_of(TriggerFxView.Kind.REVERB), 1)
	assert_eq(_fx_of(world).get_effect_start(0), Vector2(500, 520), "am getroffenen Gegner")
	var spark := _stats_with_rune(&"death_spark")
	triggers.on_deaths(
		[_death(AbilityHit.SOURCE_FIREBALL)] as Array[EnemyDeath], AbilityHit.SOURCE_FIREBALL, spark
	)
	triggers.on_main_hits([] as Array[AbilityHit], targets, spark)
	assert_eq(_fx_of(world).count_of(TriggerFxView.Kind.NOVA), 1)
	var overcharge := _stats_with_rune(&"overcharge")
	for _cast in 10:
		triggers.adapt_stats(overcharge)
		triggers.on_cast()

	assert_eq(_fx_of(world).count_of(TriggerFxView.Kind.OVERCHARGE), 1, "nur der zehnte Wurf")


func test_the_blink_bar_shows_the_bound_spell_and_its_lockout() -> void:
	var world := _world_with_trigger(&"trigger_crit")
	var bar := world.get_node("%BlinkBar") as AbilityBar
	var slot := bar.find_slot(AbilityBarSlotDef.Ability.BOUND_SPELL)
	world._caster._triggers.on_main_hits(
		_crit_hits(1, AbilityHit.SOURCE_FIREBALL), _targets_near(world), _stats_of(world)
	)

	world._update_views()

	assert_true(slot.visible)
	assert_eq(slot.get_icon(), bar.config.get_spell_icon(DungeonAbility.Id.PULSE))
	assert_true((slot.get_node("%CooldownOverlay") as ColorRect).visible, "Sperrzeit läuft")
	assert_true(slot.is_flashing())


func test_without_a_bound_spell_the_blink_bar_hides_its_slot() -> void:
	var world := build_world()

	world._update_views()

	var bar := world.get_node("%BlinkBar") as AbilityBar
	assert_false(bar.find_slot(AbilityBarSlotDef.Ability.BOUND_SPELL).visible)
	assert_null(world._caster.trigger_state)
