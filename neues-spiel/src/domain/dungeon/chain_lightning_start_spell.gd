class_name ChainLightningStartSpell
extends InstantStartSpell
## Der Kettenblitz als Start-Zauber im Dungeon (PRD Kettenblitz/Pulsschlag 5.1): Wann gewirkt wird,
## entscheidet der Takt der Basisklasse (nächster Gegner in Reichweite, Abklingzeit, Salve); ein
## Wurf trifft sofort, ohne Flug, und springt zu bis zu `jump_count` weiteren Gegnern
## (`ChainLightningPath`). Findet er kein neues Ziel, endet die Kette. Blinkfeuer und Seelenernte
## zählt `InstantStartSpell`. Zustand eines Laufs.

var _config: ChainLightningConfig
## Der Weg des letzten Wurfs (Mitten der getroffenen Gegner in ihrer Reihenfolge), für die Anzeige.
var _last_path: PackedVector2Array = PackedVector2Array()
## Die Glieder des letzten Wurfs (mit den Gabeln der Rune Gabelblitz), für die Anzeige.
var _last_links: Array[SpellImpact] = []
## Die Explosionen des Runenworts Kugelblitz im letzten Wurf (nur für die Optik).
var _last_blasts: Array[SpellImpact] = []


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


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_chain_lightning(
		stats, get_cooldown(), stats.chain_shape.get_jump_count(_config)
	)


## Ein Wurf: der erste Einschlag im Gegner `first_target_id` (ist er inzwischen tot, im nächsten
## Gegner in Reichweite von `origin`), dann die Sprünge, mit den Ketten-Runen der Werte
## (`EffectiveAbilityStats.chain_shape`). Jeder Treffer würfelt seinen Krit selbst.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	_last_path = PackedVector2Array()
	_last_links = []
	_last_blasts = []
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
	var roll_stats := _take_roll_stats(stats)
	var links := ChainLightningPath.link_chain(
		first_index,
		centers,
		radii,
		jumpable,
		roll_stats.damage,
		_config,
		false,
		roll_stats,
		rng,
		stats.chain_shape
	)
	_last_links = links
	var hits: Array[AbilityHit] = []
	for link in links:
		hits.append(
			AbilityHit.create(
				enemies[link.target_index].id, link.damage_roll.damage, link.damage_roll.is_crit
			)
		)
		_last_path.append(link.position)
	hits.append_array(RuneWordHits.ball_lightning_in_crowd(links, enemies, stats.rune_words))
	_last_blasts = RuneWordHits.ball_lightning_marks(links, stats.rune_words)
	return _attribute(hits, stats)


## Der Weg des letzten Wurfs: die Mitten der getroffenen Gegner in ihrer Reihenfolge.
func get_last_path() -> PackedVector2Array:
	return _last_path


## Die Glieder des letzten Wurfs (Einschläge an den Mitten, Gabeln mit `from_first`).
func get_last_links() -> Array[SpellImpact]:
	return _last_links


## Die Explosionen des Kugelblitzes im letzten Wurf (Mitte und Umkreis), leer ohne das Wort.
func get_last_blasts() -> Array[SpellImpact]:
	return _last_blasts


## Was die Optik vom letzten Wurf zeigt: die Glieder, dann die Explosionen.
func get_last_strike_impacts() -> Array[SpellImpact]:
	var impacts := _last_links.duplicate()
	impacts.append_array(_last_blasts)
	return impacts


## Der Index des Gegners mit dieser ID, sonst der des nächsten in Reichweite, sonst -1.
static func _find_index(
	target_id: String, origin: Vector2, enemies: Array[TargetCandidate], range_px: float
) -> int:
	for index in enemies.size():
		if enemies[index].id == target_id:
			return index
	var nearest := Targeting.find_nearest_target(origin, enemies, range_px)
	return enemies.find(nearest) if nearest != null else -1
