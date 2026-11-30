class_name DungeonTreasureGoblin
extends RefCounted
## Der Schatz-Goblin im Dungeon-Lauf (PRD_Beute_Fortschrittskette 7): Er erscheint nach dem
## `TreasureGoblinSpawnTimer` (nicht während eines Bosskampfs oder einer Welle mit Ansage, z. B.
## „Horde!“), mit Leben und EXP aus dem Referenzgegner derselben Stufe, an der Ecke der Arena, die
## am weitesten von der Figur liegt. Er erscheint nur in einem Dungeon mit Jackpot
## (`DungeonLootConfig.treasure_goblin_table`). Erlegt oder entkommen steht ein Text an seiner
## Stelle; Spritzer und Jackpot wirft `DungeonRunLoot` ins Feld. Am Ende zählt `finish` den Lauf für
## den Pech-Ausgleich und gibt die Zahlen für die Account-Stats. Der eigene Zufall (Seed des Laufs +
## 4) verschiebt die Würfe der Gegner nicht. Aus der Welt herausgelöst wie `DungeonRunLoot`; Zustand
## eines Laufs.

## Abstand des Seeds des Goblins zum Seed des Laufs (Elites + 1, Magnete + 2, Elite-Zusatz + 3).
const SEED_OFFSET: int = 4

var _config: TreasureGoblinConfig
var _dungeon: DungeonDef
var _tier: int
var _run: DungeonRun
var _horde: EnemyHorde
var _scaling: RunEnemyScaling
var _boss_hook: BossHook
var _pity: PityState
var _numbers: DungeonDamageNumbers
var _world_size: Vector2
var _dungeon_config: DungeonConfig
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _timer: TreasureGoblinSpawnTimer
var _killed_count: int = 0
var _escaped_count: int = 0


static func create(
	content: DungeonContent,
	dungeon: DungeonDef,
	tier: int,
	run: DungeonRun,
	horde: EnemyHorde,
	scaling: RunEnemyScaling,
	boss_hook: BossHook,
	pity: PityState,
	numbers: DungeonDamageNumbers,
	run_seed: int
) -> DungeonTreasureGoblin:
	var goblin := DungeonTreasureGoblin.new()
	goblin._config = content.treasure_goblin
	goblin._dungeon = dungeon
	goblin._tier = tier
	goblin._run = run
	goblin._horde = horde
	goblin._scaling = scaling
	goblin._boss_hook = boss_hook
	goblin._pity = pity
	goblin._numbers = numbers
	goblin._world_size = content.dungeon_config.world_size
	goblin._dungeon_config = content.dungeon_config
	goblin._rng.seed = run_seed + SEED_OFFSET
	var account := GameState.get_account_stats()
	var is_guaranteed := TreasureGoblinSpawnTimer.is_guaranteed_for(
		goblin._config, tier, pity, account.treasure_goblins.seen, account.dungeon_run_count
	)
	goblin._timer = TreasureGoblinSpawnTimer.create(goblin._config, is_guaranteed)
	return goblin


## Die Relikte des Laufs ändern die Chance je Prüfung (Goblinköder).
func apply_run_modifiers(modifiers: RunModifiers) -> void:
	_timer.spawn_chance_mult = modifiers.goblin_spawn_chance_mult


## Ein Takt im laufenden Lauf: Ist es Zeit, erscheint der Goblin. Gibt zurück, ob er gerade
## erschienen ist (dann zeigt die Welt die Ansage `TreasureGoblinConfig.banner_text`).
func advance(player_position: Vector2, is_endless: bool) -> bool:
	if not _has_jackpot():
		return false
	var elapsed_s := _run.get_elapsed_seconds()
	var planned_end_s := _dungeon.end_condition.get_planned_end_sec()
	if not _timer.advance(elapsed_s, planned_end_s, is_endless, _is_blocked(), _rng):
		return false
	_spawn(player_position, elapsed_s)
	return true


## Was ein Schritt der Horde für den Goblin bedeutet: erlegt oder entkommen, mit Text an der Stelle.
func on_step(step: HordeStep) -> void:
	for death in step.deaths:
		if death.enemy_def is TreasureGoblinDef:
			_killed_count += 1
			_numbers.show_hint(death.position, _config.kill_text)
			AudioService.play(SoundEvent.Id.RARE_DROP)
	for escape_position in step.escapes:
		_escaped_count += 1
		_numbers.show_hint(escape_position, _config.escape_text)
		AudioService.play(SoundEvent.Id.GOBLIN_ESCAPE)


## Am Laufende: Ein Lauf ab `min_tier` in einem Dungeon mit Goblin zählt für den Pech-Ausgleich (ein
## Treffer, wenn einer erschien). Gibt die Goblins dieses Laufs für die Account-Stats zurück.
func finish() -> TreasureGoblinStats:
	var seen := _timer.get_spawned_count()
	if _config.enabled and _has_jackpot() and _tier >= _config.min_tier:
		_pity.record_attempt(_config.pity_key, seen > 0)
	return TreasureGoblinStats.create(seen, _killed_count, _escaped_count)


func _has_jackpot() -> bool:
	return _dungeon.loot != null and _dungeon.loot.treasure_goblin_table != null


## Kein Goblin, solange der Boss kämpft oder eine Welle mit Ansage (ein Horden-Ereignis) läuft.
func _is_blocked() -> bool:
	if _boss_hook.is_fighting():
		return true
	var wave_number := _run.get_wave_number()
	if wave_number < 1 or wave_number > _dungeon.scripted_waves.size():
		return false
	return not _dungeon.scripted_waves[wave_number - 1].label.is_empty()


## Dev-Werkzeug (PRD 15): ein Goblin sofort, unabhängig vom Spawn-Timer (zählt nicht für die
## Account-Stats und den Pech-Ausgleich).
func spawn_now(player_position: Vector2) -> void:
	_spawn(player_position, _run.get_elapsed_seconds())


func _spawn(player_position: Vector2, elapsed_s: float) -> void:
	var template := _config.goblin
	var reference := _scaling.scale(template.hp_reference_enemy_id, elapsed_s)
	var elite_reference := _scaling.scale(template.hp_reference_enemy_id, elapsed_s, true)
	var goblin_def := template.duplicate() as TreasureGoblinDef
	goblin_def.hp = reference.hp * template.hp_factor
	goblin_def.xp_reward = roundi(elite_reference.xp_reward * template.xp_factor)
	var area := _horde.get_play_area(_dungeon_config)
	var spawn_position := TreasureGoblinFlee.pick_target(
		player_position,
		_world_size,
		template.edge_margin_px,
		template.target_jitter_px,
		_rng,
		area.get_origin()
	)
	var goblin := _horde.spawn(goblin_def, spawn_position, _rng) as TreasureGoblinDungeonEnemy
	goblin.prepare(_world_size, _rng.randi(), area if area.follows_player else null)
	goblin.has_entered_world = true
	AudioService.play(SoundEvent.Id.GOBLIN_SPAWN)
