class_name ChainLightningStartSpell
extends StartSpell
## Der Kettenblitz als Start-Zauber im Dungeon (PRD Kettenblitz/Pulsschlag 5.1): Wann gewirkt wird,
## entscheidet der Takt der Basisklasse (nächster Gegner in Reichweite, Abklingzeit, Salve); ein
## Wurf trifft sofort, ohne Flug, und springt zu bis zu `jump_count` weiteren Gegnern
## (`ChainLightningPath`). Findet er kein neues Ziel, endet die Kette.
##
## Blinkfeuer (Schlüsselknoten: alle Treffer der nächsten Würfe nach einem Blink kritisch) und
## Seelenernte (Stabeigenschaft: Stapel je Kill) zählt er selbst, wie `DungeonFireballShots` für den
## Feuerball. Zustand eines Laufs.

var _config: ChainLightningConfig
var _blink_crits: BlinkCritShots
var _soul_harvest: SoulHarvestStacks = SoulHarvestStacks.create(null)
## Die Gegner des letzten Schritts (wer fehlt, ist tot: Seelenernte).
var _known_enemy_ids: Dictionary[String, bool] = {}
## Der Weg des letzten Wurfs (Mitten der getroffenen Gegner in ihrer Reihenfolge), für die Anzeige.
var _last_path: PackedVector2Array = PackedVector2Array()


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(
	config: ChainLightningConfig, crit_shots_after_blink: int
) -> ChainLightningStartSpell:
	var spell := ChainLightningStartSpell.new()
	spell._config = config
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.CHAIN_LIGHTNING


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_CHAIN_LIGHTNING


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.chain_lightning


func on_blink() -> void:
	_blink_crits.on_blink()


## Ein Wurf: der erste Einschlag im Gegner `first_target_id` (ist er inzwischen tot, im nächsten
## Gegner in Reichweite von `origin`), dann die Sprünge. Gibt die Treffer zurück, dem Kettenblitz
## zugeordnet, mit dem Element und dem Zuschlag der Werte; leer ohne Ziel.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	_last_path = PackedVector2Array()
	var first_index := _find_index(first_target_id, origin, enemies, stats.range_px)
	if first_index < 0:
		return [] as Array[AbilityHit]
	var centers: Array[Vector2] = []
	var radii := PackedFloat32Array()
	var jumpable: Array[bool] = []
	for enemy in enemies:
		centers.append(enemy.position)
		radii.append(enemy.radius)
		jumpable.append(true)
	_soul_harvest.set_trait(stats.talents.soul_harvest)
	var is_forced_crit := _blink_crits.take_shot()
	var roll_stats := SpellCombatStats.create(
		0.0, 1.0 if is_forced_crit else stats.crit_chance, stats.crit_damage, 0.0
	)
	var links := ChainLightningPath.link_chain(
		first_index,
		centers,
		radii,
		jumpable,
		stats.damage_per_hit * _soul_harvest.get_damage_factor(),
		_config,
		false,
		roll_stats,
		rng
	)
	var hits: Array[AbilityHit] = []
	for link in links:
		var hit := AbilityHit.create(
			enemies[link.target_index].id, link.damage_roll.damage, link.damage_roll.is_crit
		)
		hit.element = stats.element
		hit.status_power_bonus = stats.status_power_bonus
		hits.append(hit)
		_last_path.append(link.position)
	return AbilityHit.attribute_all(hits, AbilityHit.SOURCE_CHAIN_LIGHTNING)


## Seelenernte: Wer seit dem letzten Schritt aus der Liste der Gegner fehlt, ist gestorben; jeder
## gibt einen Stapel. Die Stapel laufen mit der Zeit ab. Einmal je Bild.
func track_kills(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	_soul_harvest.advance(delta_ms)
	var alive_ids: Dictionary[String, bool] = {}
	for enemy in enemies:
		alive_ids[enemy.id] = true
	var kills := 0
	for enemy_id in _known_enemy_ids:
		if not alive_ids.has(enemy_id):
			kills += 1
	_known_enemy_ids = alive_ids
	_soul_harvest.add(kills)


## Die Stapel der Seelenernte gerade (0 ohne die Stabeigenschaft).
func get_soul_harvest_count() -> int:
	return _soul_harvest.get_count()


## Der Weg des letzten Wurfs: die Mitten der getroffenen Gegner in ihrer Reihenfolge.
func get_last_path() -> PackedVector2Array:
	return _last_path


## Der Index des Gegners mit dieser ID, sonst der des nächsten in Reichweite, sonst -1.
static func _find_index(
	target_id: String, origin: Vector2, enemies: Array[TargetCandidate], range_px: float
) -> int:
	for index in enemies.size():
		if enemies[index].id == target_id:
			return index
	var nearest := Targeting.find_nearest_target(origin, enemies, range_px)
	return enemies.find(nearest) if nearest != null else -1
