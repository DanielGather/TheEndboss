class_name ChainLightningStartSpell
extends InstantStartSpell
## Der Kettenblitz als Start-Zauber im Dungeon (PRD Kettenblitz/Pulsschlag 5.1): Wann gewirkt wird,
## entscheidet der Takt der Basisklasse (nächster Gegner in Reichweite, Abklingzeit, Salve); ein
## Wurf trifft sofort, ohne Flug, und springt zu bis zu `jump_count` weiteren Gegnern
## (`ChainLightningPath`). Findet er kein neues Ziel, endet die Kette. Blinkfeuer und Seelenernte
## zählt `InstantStartSpell`. Die Talente des Kettenblitz-Baums (nur im Dungeon,
## `EffectiveAbilityStats.chain_talents`) wirken auf die Kette (`ChainShape.with_talents`), Statik
## und Entladung über die Strecke, die die Figur seit dem letzten Wurf gelaufen ist, Nachzucken über
## `advance_ground`. Zustand eines Laufs.

var _config: ChainLightningConfig
## Der Weg des letzten Wurfs (Mitten der getroffenen Gegner in ihrer Reihenfolge), für die Anzeige.
var _last_path: PackedVector2Array = PackedVector2Array()
## Die Glieder des letzten Wurfs (mit den Gabeln der Rune Gabelblitz), für die Anzeige.
var _last_links: Array[SpellImpact] = []
## Die Explosionen des Runenworts Kugelblitz im letzten Wurf (nur für die Optik).
var _last_blasts: Array[SpellImpact] = []
## Die Nachzuckungen (Talent Nachzucken), die noch warten.
var _twitches: ChainTwitches = ChainTwitches.new()
## Die Strecke, die die Figur seit dem letzten Wurf gelaufen ist (Talent Statik; ein Blink zählt
## mit), und wo sie zuletzt stand.
var _walked_px: float = 0.0
var _last_figure_position: Vector2 = Vector2.INF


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


func note_figure_position(position: Vector2) -> void:
	if _last_figure_position != Vector2.INF:
		_walked_px += _last_figure_position.distance_to(position)
	_last_figure_position = position


## Ein Bild der Nachzuckungen: die fälligen an Gegnern, die noch leben.
func advance_ground(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	return _twitches.advance(delta_ms, enemies)


## Ein Wurf: der erste Einschlag im Gegner `first_target_id` (ist er inzwischen tot, im nächsten
## Gegner in Reichweite von `origin`), dann die Sprünge, mit den Ketten-Runen und den Talenten der
## Werte (`EffectiveAbilityStats.chain_shape`, `chain_talents`). Jeder Treffer würfelt seinen Krit
## selbst. Der Wurf verbraucht die Ladung der Statik; der Kugelblitz zündet am Ende der Kette vor
## dem Rückschlag.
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
	var talents := stats.chain_talents
	var charge_factor := 1.0 + talents.get_static_bonus_percent(_walked_px) / 100.0
	var is_discharge := talents.discharges and talents.is_fully_charged(_walked_px)
	_walked_px = 0.0
	var centers: Array[Vector2] = []
	var radii := PackedFloat32Array()
	var jumpable: Array[bool] = []
	var shocked: Array[bool] = []
	for enemy in enemies:
		centers.append(enemy.position)
		radii.append(enemy.radius)
		jumpable.append(true)
		shocked.append(enemy.is_shocked)
	var roll_stats := _take_roll_stats(stats)
	roll_stats = SpellCombatStats.create(
		roll_stats.damage * charge_factor, roll_stats.crit_chance, roll_stats.crit_damage, 0.0
	)
	var shape := stats.chain_shape.with_talents(talents, shocked)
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
		shape
	)
	if is_discharge and stats.trade_shape.allows_crit():
		ChainLightningPath.force_first_crit(links, roll_stats.crit_damage)
	var blast_hits := RuneWordHits.ball_lightning_in_crowd(links, enemies, stats.rune_words)
	_last_blasts = RuneWordHits.ball_lightning_marks(links, stats.rune_words)
	ChainLightningPath.add_return_strike(
		links,
		roll_stats.damage * shape.get_first_hit_factor(),
		talents.return_damage_percent,
		roll_stats,
		rng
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
	_queue_twitches(hits, stats)
	hits.append_array(blast_hits)
	return _attribute(hits, stats)


## Nachzucken: Jeder Treffer der Kette zuckt nach der Zeit des Talents mit seinem Anteil nach, als
## Takt mit dem Element der Werte (kein Krit, kein Zustand, kein Auslöser je Treffer, kein Stapel
## der Kunstwerke), dem Zauber zugeordnet. Ein Kill durch Zucken ist ein Kill des Kettenblitzes.
func _queue_twitches(link_hits: Array[AbilityHit], stats: EffectiveAbilityStats) -> void:
	var talents := stats.chain_talents
	if not talents.has_twitch():
		return
	for hit in link_hits:
		var twitch := AbilityHit.create(hit.target_id, hit.amount * talents.twitch_percent / 100.0)
		twitch.is_burn = true
		twitch.is_minor_tick = true
		twitch.element = stats.element
		twitch.source_ability_id = get_source_id()
		_twitches.add(twitch, talents.twitch_delay_ms)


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
