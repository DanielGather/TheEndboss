extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 5.3, 5.4, Etappe 11): Im Dungeon zünden die fünf
# Auslöser-Runen den gebundenen Zauber (Krit, Kill, Blink, Takt, Schmerz), höchstens so oft, wie die
# Sperrzeit erlaubt; nur der Hauptzauber löst aus, nie der gebundene Zauber selbst (keine Kette).
# Widerhall, Todesfunke und Überladung wirken ohne Bindungsplatz, mit ihren Obergrenzen. Erwartete
# Werte aus `rune_catalog.tres` (PRD 5.3/5.4).

const STAFF: String = "staff-triggers"
const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const FRAME_MS: float = 16.0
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


func _pending_of(world: DungeonWorld) -> int:
	return world._caster.get_bound()._pending.size()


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


func test_twenty_crits_at_once_fire_the_bound_spell_once() -> void:
	var world := _world_with_trigger(&"trigger_crit")
	var triggers := world._caster._triggers

	triggers.on_main_hits(
		_crit_hits(20, AbilityHit.SOURCE_FIREBALL), _targets_near(world), _stats_of(world)
	)

	assert_eq(_pending_of(world), 1, "Sperrzeit: einmal")


func test_the_crit_trigger_fires_again_after_its_lockout() -> void:
	var world := _world_with_trigger(&"trigger_crit", 2)
	var triggers := world._caster._triggers
	var lockout_ms := _catalog.get_trigger_rune(&"trigger_crit").get_lockout_ms(2)
	assert_eq(lockout_ms, 1200, "Stufe 2: 1,2 s")
	var hits := _crit_hits(1, AbilityHit.SOURCE_FIREBALL)
	triggers.on_main_hits(hits, _targets_near(world), _stats_of(world))

	triggers.advance(lockout_ms - 1.0, null)
	triggers.on_main_hits(hits, _targets_near(world), _stats_of(world))
	assert_eq(_pending_of(world), 1, "noch gesperrt")
	triggers.advance(1.0, null)
	triggers.on_main_hits(hits, _targets_near(world), _stats_of(world))

	assert_eq(_pending_of(world), 2)


## Der Hauptzauber ist abgeschaltet (Dev-Schalter), seine Werte stehen trotzdem bereit: So sieht
## der Test nur die Treffer des gebundenen Pulses, alle kritisch.
func test_crits_of_the_bound_spell_do_not_fire_it_again() -> void:
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := _world_with_trigger(&"trigger_crit")
	var bound := world._caster.get_bound()
	var targets := _targets_near(world)
	world._ability_character_stats.crit_chance = 1.0
	world._caster._last_stats = _stats_of(world)
	bound.fire(targets[0].position, ENEMY_ID)

	var hits: Array[AbilityHit] = []
	for _frame in 30:
		world._caster.cast(FRAME_MS, targets, world._ability_character_stats, world._vitals, true)
		hits.append_array(world._caster.advance(FRAME_MS, targets, config.world_size, true))

	var bound_crits := hits.filter(
		func(hit: AbilityHit) -> bool: return hit.is_crit and hit.source_ability_id == &"pulse"
	)
	assert_false(bound_crits.is_empty(), "der gebundene Puls hat kritisch getroffen")
	assert_eq(_pending_of(world), 0, "seine Krits zünden ihn nicht erneut")


func test_a_kill_by_the_main_spell_fires_at_the_place_of_death_kills_of_others_do_not() -> void:
	var world := _world_with_trigger(&"trigger_kill")
	var behaviors: UpgradeBehaviors = world._behaviors

	behaviors.on_deaths([_death(AbilityHit.SOURCE_PULSE)] as Array[EnemyDeath])
	behaviors.on_deaths([_death(AbilityHit.SOURCE_REVERB)] as Array[EnemyDeath])
	assert_eq(
		_pending_of(world), 0, "Kills des gebundenen Zaubers und eines Widerhalls zählen nicht"
	)
	behaviors.on_deaths(
		(
			[_death(AbilityHit.SOURCE_FIREBALL), _death(AbilityHit.SOURCE_FIREBALL)]
			as Array[EnemyDeath]
		)
	)

	assert_eq(_pending_of(world), 1, "zwei Kills, eine Sperrzeit")
	assert_eq(world._caster.get_bound()._pending[0].position, Vector2(500, 500))


func test_a_blink_fires_the_bound_spell_two_times_at_its_start() -> void:
	var world := _world_with_trigger(&"trigger_blink")
	var triggers := world._caster._triggers
	var interval := _catalog.bound_spell.blink_repeat_interval_ms
	triggers.on_blink(Vector2(300, 400))

	triggers.advance(FRAME_MS, null)
	assert_eq(_pending_of(world), 1, "der erste sofort")
	triggers.advance(interval, null)
	triggers.advance(interval, null)

	assert_eq(_pending_of(world), 2, "Stufe 1: zweimal")
	assert_eq(world._caster.get_bound()._pending[1].position, Vector2(300, 400))


func test_every_sixth_cast_fires_the_cadence_trigger() -> void:
	var world := _world_with_trigger(&"trigger_cadence")
	var triggers := world._caster._triggers

	for _cast in 5:
		triggers.on_cast()
	assert_eq(_pending_of(world), 0)
	triggers.on_cast()

	assert_eq(_pending_of(world), 1, "Stufe 1: jeder 6. Wurf")


func test_damage_to_the_figure_fires_the_pain_trigger_once_per_lockout() -> void:
	var world := _world_with_trigger(&"trigger_pain")
	var triggers := world._caster._triggers
	var vitals: PlayerVitals = world._vitals

	for _hit in 5:
		vitals.take_damage(1.0)
		triggers.advance(FRAME_MS, vitals)

	assert_eq(_pending_of(world), 1, "Sperrzeit 3 s")
	assert_eq(world._caster.get_bound()._pending[0].target_id, "", "um die Figur")


func test_the_kill_trigger_ignores_crits_and_the_crit_trigger_ignores_kills() -> void:
	var world := _world_with_trigger(&"trigger_kill")
	var triggers := world._caster._triggers

	triggers.on_main_hits(
		_crit_hits(3, AbilityHit.SOURCE_FIREBALL), _targets_near(world), _stats_of(world)
	)

	assert_eq(_pending_of(world), 0)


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


func test_reverb_hits_the_same_target_again_at_most_twice_a_second() -> void:
	var triggers := DungeonTriggers.create(null, null)
	var stats := _stats_with_rune(&"reverb")
	var targets: Array[TargetCandidate] = [TargetCandidate.create(ENEMY_ID, Vector2.ZERO, 20.0)]

	var reverbs := triggers.on_main_hits(_crit_hits(5, AbilityHit.SOURCE_FIREBALL), targets, stats)

	assert_eq(reverbs.size(), 2, "höchstens 2 je Sekunde")
	for reverb in reverbs:
		assert_eq(reverb.target_id, ENEMY_ID)
		assert_almost_eq(reverb.amount, 10.0 * 0.4, 0.0001, "Stufe 1: 40 %")
		assert_false(reverb.is_crit, "ein Widerhall hallt nicht wider")
		assert_eq(reverb.source_ability_id, AbilityHit.SOURCE_REVERB)
	triggers.advance(1000.0, null)
	assert_eq(
		triggers.on_main_hits(_crit_hits(1, AbilityHit.SOURCE_FIREBALL), targets, stats).size(), 1
	)


func test_a_kill_of_the_main_spell_sparks_a_nova_a_nova_kill_does_not() -> void:
	var triggers := DungeonTriggers.create(null, null)
	var stats := _stats_with_rune(&"death_spark")
	var near := TargetCandidate.create("near", Vector2(500, 540), 10.0)
	var far := TargetCandidate.create("far", Vector2(900, 500), 10.0)
	var targets: Array[TargetCandidate] = [near, far]

	triggers.on_deaths(
		[_death(AbilityHit.SOURCE_DEATH_SPARK)] as Array[EnemyDeath],
		AbilityHit.SOURCE_FIREBALL,
		stats
	)
	assert_true(triggers.on_main_hits([] as Array[AbilityHit], targets, stats).is_empty())
	triggers.on_deaths(
		[_death(AbilityHit.SOURCE_FIREBALL)] as Array[EnemyDeath], AbilityHit.SOURCE_FIREBALL, stats
	)
	var novas := triggers.on_main_hits([] as Array[AbilityHit], targets, stats)

	assert_eq(novas.size(), 1, "nur der Gegner im Umkreis 80")
	assert_eq(novas[0].target_id, "near")
	assert_almost_eq(novas[0].amount, stats.damage_per_hit * 0.5, 0.0001, "Stufe 1: 50 %")
	assert_eq(novas[0].source_ability_id, AbilityHit.SOURCE_DEATH_SPARK)
	assert_eq(novas[0].element, stats.element)


func test_at_most_four_novas_a_second() -> void:
	var triggers := DungeonTriggers.create(null, null)
	var stats := _stats_with_rune(&"death_spark")
	var deaths: Array[EnemyDeath] = []
	for _kill in 6:
		deaths.append(_death(AbilityHit.SOURCE_FIREBALL))
	var targets: Array[TargetCandidate] = [TargetCandidate.create("near", Vector2(500, 500), 10.0)]

	triggers.on_deaths(deaths, AbilityHit.SOURCE_FIREBALL, stats)

	assert_eq(triggers.on_main_hits([] as Array[AbilityHit], targets, stats).size(), 4)


func test_every_tenth_cast_is_overcharged() -> void:
	var triggers := DungeonTriggers.create(null, null)
	var stats := _stats_with_rune(&"overcharge")
	var factors: Array[float] = []
	for _cast in 10:
		var adapted := triggers.adapt_stats(stats)
		factors.append(adapted.damage_per_hit / stats.damage_per_hit)
		triggers.on_cast()

	var expected: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.5]
	assert_eq(factors, expected)
	for _cast in 9:
		triggers.on_cast()
	var overcharged := triggers.adapt_stats(stats)
	assert_almost_eq(overcharged.area_factor, stats.area_factor * 2.0, 0.0001, "doppelt so groß")


func test_the_world_fires_the_kill_trigger_when_the_fireball_kills() -> void:
	without_waves()
	var world := _world_with_trigger(&"trigger_kill")
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(200, 0))
	enemy.hp = 1.0

	var frames := 0
	var rune: TriggerRuneState = world._caster._triggers._rune
	while rune._lockout_left_ms <= 0.0 and frames < 300:
		world.run_frame(FRAME_S)
		frames += 1

	assert_lt(frames, 300, "der Feuerball tötet, der Todes-Auslöser zündet (Sperrzeit läuft)")
	assert_true(enemy.is_dying() or enemy.hp <= 0.0)


## Ein Eisenstab mit dem Feuerball und `support_id` im ersten Platz (leer: keiner), ohne Wellen.
func _world_with_support(support_id: StringName) -> DungeonWorld:
	var staff := GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {}
	if not support_id.is_empty():
		supports[0] = SocketedRune.create(support_id, 1)
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_FIREBALL, supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	without_waves()
	return build_world()


## Wie viel Leben ein zäher Gegner beim ersten Treffer verliert (sicherer Krit, höchstens 300
## Bilder).
func _first_hit_loss(support_id: StringName) -> float:
	var world := _world_with_support(support_id)
	world._ability_character_stats.crit_chance = 1.0
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(200, 0))
	enemy.hp = 100000.0
	var frames := 0
	while enemy.hp >= 100000.0 and frames < 300:
		world.run_frame(FRAME_S)
		frames += 1
	assert_lt(frames, 300, "der Feuerball trifft")
	return 100000.0 - enemy.hp


## In der echten Welt: Mit Widerhall verliert der Gegner beim ersten Krit 140 % statt 100 %
## (derselbe Wurf, Stufe 1: 40 % mehr).
func test_in_the_world_reverb_hits_the_target_again() -> void:
	var plain := _first_hit_loss(&"")
	var echoed := _first_hit_loss(&"reverb")

	assert_almost_eq(echoed, plain * 1.4, plain * 0.01)


## In der echten Welt: Der Feuerball tötet einen Gegner, die Nova tötet den daneben (Quelle
## Todesfunke), bevor der nächste Feuerball ihn erreicht.
func test_in_the_world_a_kill_sparks_a_nova_that_kills_the_neighbour() -> void:
	var world := _world_with_support(&"death_spark")
	var start := world.get_player().position + Vector2(200, 0)
	var first := spawn_enemy(world, "skeleton_melee", start)
	first.hp = 1.0
	var neighbour := spawn_enemy(world, "skeleton_melee", start + Vector2(0, 50))
	# Die Nova macht 50 % eines Treffers (ein neuer Charakter trifft mit etwa 1,15).
	neighbour.hp = 0.1

	var frames := 0
	while (
		(first.killed_by_ability_id.is_empty() or neighbour.killed_by_ability_id.is_empty())
		and frames < 300
	):
		world.run_frame(FRAME_S)
		frames += 1

	# Beide laufen auf die Figur zu; welcher zuerst getroffen wird, ist offen.
	assert_lt(frames, 300)
	var sources: Array[StringName] = [first.killed_by_ability_id, neighbour.killed_by_ability_id]
	sources.sort()
	assert_eq(
		sources, [AbilityHit.SOURCE_DEATH_SPARK, AbilityHit.SOURCE_FIREBALL] as Array[StringName]
	)
