class_name DungeonRunSimulation
extends RefCounted
## Ein simulierter Dungeon-Lauf (PRD Balancing-Simulation 2.4): derselbe Lauf wie in der Welt
## (`DungeonRun`, `RunSpawner`, `EnemyHorde`, `FireballAutoCast`, `DungeonFireballShots`,
## `UnlockedAbilities`, `DungeonHitApplier`, `RunLeveling`, Funkenseelen, Phönixasche), in festen
## Schritten und mit einem Zufall aus festem Seed. Der Feuerball zielt und feuert von selbst wie im
## Spiel. Statt Tastatur gelten Annahmen:
##
## - Die Figur läuft von nahen Gegnern weg und dabei zurück zur Mitte (`SimulatedMovement`, Daniel
##   19.11.2026); jedem Treffer, der sie trotzdem erreicht, weicht sie mit der Chance seiner
##   Mechanik aus (`DodgeHitFilter`, `SimulationAssumptionsConfig`).
## - Sie sammelt jeden EXP-Orb ein, sobald er fällt (ein Spieler läuft die Orbs ab).
## - Beim Level-up wählt sie zufällig eine der angebotenen Karten, ohne neu zu würfeln (Daniel,
##   19.11.2026).
## - Kein Blink, keine Beute, keine Kunstwerke (die Referenzfiguren tragen keine), keine Dungeon-
##   Modifikatoren außer denen der Stufe, kein Endlos-Modus.
##
## Ein Schritt folgt der Reihenfolge eines Bildes der Welt (`DungeonWorld._run_running_frame`).

var _content: GameContent
var _assumptions: SimulationAssumptionsConfig
var _config: DungeonConfig
var _dungeon: DungeonDef
var _tier: int
var _fighter: SimulatedFighter
var _rng: RandomNumberGenerator
var _run: DungeonRun
var _modifiers: ActiveModifiers
var _boss_hook: BossHook
var _spawner: RunSpawner
var _horde: EnemyHorde = EnemyHorde.new()
var _vitals: PlayerVitals = null
var _auto_cast: FireballAutoCast = FireballAutoCast.new()
var _shots: DungeonFireballShots
var _unlocked: UnlockedAbilities
var _hit_applier: DungeonHitApplier
var _lifesteal_budget: LifestealBudget = LifestealBudget.new()
var _sparks: SparkField = SparkField.new()
var _dodge_filter: DodgeHitFilter
var _upgrade_options: Array[AbilityUpgradeOption] = []
## Was vor den Upgrades des Laufs auf den Feuerball wirkt (Talente, Schlüsselknoten).
var _mastery_effects: Array[AbilityUpgradeEffect] = []
var _position: Vector2
## Getötete Elites dieses Laufs (`SimulationRunResult.elite_kills`).
var _elite_kills: int = 0
var _facing: PlayerMovement.Facing = PlayerMovement.Facing.RIGHT
var _run_bonuses: AbilityEffectTally = AbilityEffectTally.new()
var _character_stats: AbilityCharacterStats


static func create(
	dungeon: DungeonDef, tier: int, fighter: SimulatedFighter, content: GameContent, run_seed: int
) -> DungeonRunSimulation:
	var simulation := DungeonRunSimulation.new()
	simulation._content = content
	simulation._assumptions = content.simulation
	simulation._config = content.dungeon.dungeon_config
	simulation._dungeon = dungeon
	simulation._tier = tier
	simulation._fighter = fighter
	simulation._mastery_effects = fighter.get_fireball_mastery_effects()
	simulation._rng = RandomNumberGenerator.new()
	simulation._rng.seed = run_seed
	simulation._position = simulation._config.player_start
	simulation._setup_run()
	simulation._setup_abilities()
	simulation._refresh_stats()
	return simulation


## Läuft bis zum Ende des Dungeons, zum Tod oder zum Zeitlimit und gibt das Ergebnis zurück.
func run() -> SimulationRunResult:
	_run.start()
	var step_ms := _assumptions.time_step_ms
	while _run.is_running():
		if _run.get_elapsed_seconds() >= _assumptions.time_limit_s:
			return _result(true)
		_step(step_ms)
	return _result(false)


## Der Lauf (zum Prüfen: Level, Upgrades, Kills).
func get_run() -> DungeonRun:
	return _run


## Lauf, Stufe, Gegnerwerte und Spawner wie `DungeonWorld._select`; der Tod beendet den Lauf sofort.
func _setup_run() -> void:
	var dungeon_content := _content.dungeon
	var abilities := dungeon_content.abilities
	_run = DungeonRun.create(_config, _dungeon, 0.0)
	_modifiers = ActiveModifiers.create(
		dungeon_content.find_active_modifiers(_dungeon, _tier, PackedStringArray())
	)
	_run.get_leveling().get_upgrades().configure(abilities.upgrades, abilities.get_ability_tags())
	var enemy_scaling := RunEnemyScaling.create(
		dungeon_content.create_resolver(), _dungeon, dungeon_content.enemies, _tier, _modifiers
	)
	_boss_hook = BossHook.create(_dungeon.boss)
	var elite_rng := RandomNumberGenerator.new()
	elite_rng.seed = _rng.seed + 1
	_spawner = RunSpawner.create(
		_horde,
		_rng,
		elite_rng,
		dungeon_content,
		_dungeon,
		_tier,
		enemy_scaling,
		_modifiers,
		_boss_hook
	)
	_dodge_filter = DodgeHitFilter.create(
		_assumptions, _rng, func() -> bool: return false, func() -> void: pass
	)
	_horde.hit_filter = _dodge_filter


## Feuerbälle, freigeschaltete Fähigkeiten, Trefferanwendung und die Karten des Level-ups (mit den
## Meisterkarten der Talente der Figur).
func _setup_abilities() -> void:
	var dungeon_content := _content.dungeon
	_shots = DungeonFireballShots.create(_assumptions.fireball_config)
	_unlocked = UnlockedAbilities.create(dungeon_content.abilities, _config.upgrade_limits)
	_hit_applier = DungeonHitApplier.create(
		_horde, HitNumberDisplay.new(), _lifesteal_budget, dungeon_content
	)
	_upgrade_options = LevelUpChoices.filter_for_run(
		dungeon_content.abilities.upgrades,
		[] as Array[DungeonAbility.Id],
		_fighter.talent_node_ids,
		false
	)


func _step(delta_ms: float) -> void:
	_run.advance_time(delta_ms)
	_move(delta_ms)
	_vitals.tick(delta_ms)
	_vitals.regenerate(_character_stats.hp_regen, delta_ms, _config.hp_regen_enabled)
	_lifesteal_budget.refill(delta_ms, _vitals.max_hp, _content.dungeon.lifesteal_rules)
	_spawner.spawn_enemies(_run.get_elapsed_seconds(), delta_ms)
	var horde_step := _horde.update(delta_ms, _get_hitbox(), _config, _rng)
	_damage_player(horde_step.damage_to_player)
	for debuff in horde_step.debuffs:
		if not _vitals.is_invulnerable():
			_vitals.debuffs.apply(debuff)
	_apply_hits(horde_step.burn_hits)
	_run.record_deaths(horde_step.deaths)
	for death in horde_step.deaths:
		if death.is_elite:
			_elite_kills += 1
	_spawner.spawn_splits(horde_step.deaths, _run.get_elapsed_seconds())
	if not _run.is_running():
		return
	var targets := _horde.get_targets()
	_fire_fireball(delta_ms, targets)
	var fireball_hits := _shots.advance(delta_ms, targets, _config.world_size, _position).hits
	_apply_hits(
		AbilityHit.scale_lifesteal_all(
			fireball_hits, _content.dungeon.abilities.fireball.traits.lifesteal_coefficient
		)
	)
	_advance_unlocked_abilities(delta_ms)
	_advance_sparks(delta_ms, _collect_orbs(horde_step.deaths))
	_run.check_end(_horde.get_alive_count(), _boss_hook.is_killed())


## Die Figur läuft einen Schritt wie mit gehaltener Taste (`PlayerCharacter.advance`): weg von den
## Gegnern in der Nähe, zurück zur Mitte; ohne Gegner in der Nähe steht sie.
func _move(delta_ms: float) -> void:
	var threats: Array[Vector2] = []
	for enemy in _horde.get_enemies():
		threats.append(enemy.position)
	var direction := SimulatedMovement.kite_direction(
		_position,
		threats,
		_config.world_size,
		_assumptions.kite_threat_radius_px,
		_assumptions.kite_center_pull
	)
	_facing = PlayerMovement.resolve_facing(direction, _facing)
	_position = PlayerMovement.advance_position(
		_position,
		direction,
		_character_stats.move_speed,
		delta_ms / 1000.0,
		_get_hitbox().radius,
		_config.world_size
	)


## Die Position der Figur (zum Prüfen).
func get_position() -> Vector2:
	return _position


## Schaden an der Figur wie `DungeonWorld._damage_player`: Unverwundbar zählt er nicht; bei 0 Leben
## fängt Phönixasche den Tod ab, sonst endet der Lauf.
func _damage_player(amount: float) -> void:
	if amount <= 0.0 or _vitals.is_invulnerable():
		return
	_vitals.take_damage(amount)
	if _vitals.is_alive() or _revive_with_phoenix_ash():
		return
	_run.report_death()


func _revive_with_phoenix_ash() -> bool:
	var revive := PhoenixRevive.try_revive(
		_run_bonuses,
		_run.get_leveling().get_upgrades(),
		_vitals,
		_compute_fireball_stats().damage_per_hit
	)
	if revive == null:
		return false
	_apply_hits(revive.create_hits(_position, _horde.get_targets()))
	return true


## Der Feuerball wie `DungeonSpellcaster.cast`: der nächste Gegner in Reichweite, Blick zu ihm,
## Abschuss an der Stabspitze gerade auf ihn.
func _fire_fireball(delta_ms: float, targets: Array[TargetCandidate]) -> void:
	var stats := _shots.adapt(_compute_fireball_stats(), _vitals.hp / _vitals.max_hp)
	var target := _auto_cast.advance(
		delta_ms, _position, targets, stats, _config.cooldown_while_no_target
	)
	if target == null:
		return
	var wizard := _assumptions.wizard_config
	_facing = PlayerMovement.resolve_facing_toward_aim(
		target.position.x - _position.x, _facing, wizard.facing_deadzone_px
	)
	var muzzle := PlayerBody.get_muzzle_position(_position, _facing, wizard)
	var angle := Aim.launch_angle_rad(_position, muzzle, target.position)
	_shots.launch_shot(stats, angle, muzzle, _rng)


## Die Werte des Feuerballs: Charakterwerte, Talente und Schlüsselknoten der Figur, dann die
## Upgrades des Laufs (wie `DungeonSpellcaster.compute_stats`).
func _compute_fireball_stats() -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_content.dungeon.abilities.fireball,
		_character_stats,
		_applicable_effects(DungeonAbility.Id.FIREBALL),
		_config.upgrade_limits,
		_mastery_effects
	)


func _advance_unlocked_abilities(delta_ms: float) -> void:
	var frame := AbilityFrame.create(
		_character_stats, _applicable_effects, _run_bonuses, _position, _config.world_size, _rng
	)
	_apply_hits(_unlocked.advance(delta_ms, _horde.get_targets(), frame))
	for enemy_id in _unlocked.pulls:
		var pulled_enemy := _horde.get_enemy(int(enemy_id))
		if pulled_enemy != null:
			pulled_enemy.position += _unlocked.pulls[enemy_id]


## Funkenseelen wie `UpgradeBehaviors.advance_sparks` (ohne Kunstwerke): Jeder eingesammelte Orb
## schießt Funken auf die nächsten Gegner, mit einem Anteil am Schaden des Feuerballs.
func _advance_sparks(delta_ms: float, collected_orbs: int) -> void:
	var params := _run_bonuses.spark_souls_params
	if params == null:
		return
	var targets := _horde.get_targets()
	if collected_orbs > 0:
		var fireball := _compute_fireball_stats()
		_sparks.spawn(
			_position,
			collected_orbs * _run_bonuses.sparks_per_orb,
			_run_bonuses.spark_pierce,
			params,
			targets,
			SpellCombatStats.create(
				fireball.damage_per_hit * params.damage_ratio,
				fireball.crit_chance,
				fireball.crit_damage,
				0.0
			),
			_rng
		)
	_apply_hits(_sparks.advance(delta_ms, targets, params))


## Treffer anwenden wie `DungeonWorld._apply_hits` (ohne Kunstwerke): Schaden, dann Lebensraub.
func _apply_hits(hits: Array[AbilityHit]) -> void:
	if hits.is_empty():
		return
	var lifesteal_heal := _hit_applier.apply(hits, _position, _character_stats, _unlocked, _run)
	_hit_applier.heal_by_lifesteal(lifesteal_heal, _vitals, _position)


## Die EXP der Gestorbenen: Die Figur sammelt jeden Orb gleich ein. Gibt die Zahl der Orbs zurück.
func _collect_orbs(deaths: Array[EnemyDeath]) -> int:
	var xp := 0
	for death in deaths:
		xp += death.enemy_def.xp_reward
	_gain_xp(xp)
	return deaths.size()


## EXP gutschreiben; jedes erreichte Level bekommt seine Karten, und die Figur wählt zufällig eine
## (wie `DungeonWorld._offer_next_level_up`, ohne Pause). Ein Level ohne Karten verfällt.
func _gain_xp(amount: int) -> void:
	if amount <= 0 or not _fighter.takes_cards:
		return
	var leveling := _run.get_leveling()
	leveling.gain_xp(amount)
	while leveling.take_pending_level_up():
		var choices := leveling.roll_level_up(
			_upgrade_options, _content.dungeon.upgrade_pool, _rng, false
		)
		if not choices.is_empty():
			_choose(choices[_rng.randi_range(0, choices.size() - 1)])


## Die Wahl gilt sofort (wie `DungeonWorld._apply_chosen_option`): Stufe merken, Sofortwirkung,
## Werte und Fähigkeiten neu rechnen.
func _choose(option: AbilityUpgradeOption) -> void:
	var leveling := _run.get_leveling()
	leveling.choose_upgrade(option)
	var stack := leveling.get_upgrades().get_stacks(option.id)
	InstantUpgradeEffects.apply(option.get_effect_for_stack(stack), _vitals, leveling)
	_refresh_stats()
	_unlocked.sync(_run_bonuses.unlocked_abilities)


## Die Endwerte im Dungeon (wie `DungeonWorld._refresh_stats`): Gewichtung des Dungeons und der
## Stufe, Modifikatoren, Upgrades des Laufs. Ein höheres maximales Leben heilt nicht.
func _refresh_stats() -> void:
	var final_stats := DungeonStatCalc.compute_dungeon_stats(
		_fighter.final_stats, _content, _dungeon, _tier
	)
	_modifiers.apply_to_player(final_stats)
	_run_bonuses = AbilityEffectTally.from_effects(
		_run.get_leveling().get_upgrades().get_chosen_effects()
	)
	_character_stats = AbilityCharacterStats.from_final_stats(
		final_stats, _content.character_config
	)
	_character_stats = _character_stats.with_run_bonuses(_run_bonuses)
	if _vitals == null:
		_vitals = PlayerVitals.create(
			final_stats.max_hp.total, _assumptions.player_combat_config.barrier
		)
	_vitals.set_maximums(final_stats.max_hp.total, final_stats.barrier.total)


## Die gewählten Upgrade-Effekte, die für diese Fähigkeit gelten; davor, was der Passivbaum ihr
## gibt (die Fertigkeit des Stabs bekommt das mit Runen und Talenten, wie im Spiel).
func _applicable_effects(ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]:
	var abilities := _content.dungeon.abilities
	var ability_tags := abilities.get_ability_tags()[ability_id]
	var passive_effects: Array[AbilityUpgradeEffect] = []
	if ability_id != DungeonAbility.BASE_ABILITY:
		passive_effects = _fighter.get_passive_effects_for_tags(ability_tags)
	return AbilityStats.select_applicable_upgrade_effects(
		ability_id,
		_run.get_leveling().get_chosen_upgrade_ids(),
		abilities.upgrades,
		ability_tags,
		passive_effects
	)


func _get_hitbox() -> CircleHitbox:
	return PlayerBody.get_hitbox(_position, _assumptions.wizard_config)


func _result(timed_out: bool) -> SimulationRunResult:
	var is_cleared := _dungeon.is_run_cleared(
		_run.get_ending() == DungeonRun.Ending.COMPLETED, _run.get_elapsed_seconds()
	)
	var result := SimulationRunResult.create(
		is_cleared,
		timed_out,
		_run.get_elapsed_seconds(),
		clampf(_vitals.hp / _vitals.max_hp, 0.0, 1.0),
		_dodge_filter.hits,
		_dodge_filter.dodges,
		0
	)
	result.damage_dealt = _run.get_damage_dealt()
	result.elite_kills = _elite_kills
	return result
