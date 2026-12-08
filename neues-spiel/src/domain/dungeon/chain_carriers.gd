class_name ChainCarriers
extends RefCounted
## Die Träger des Kettenblitzes (PRD Karten, Builds und Entwicklungen 9.4): Blitzkugel (Kugeln
## wandern zur größten Gegnergruppe, jeder Wurf startet zusätzlich an ihnen), Sturmgewitter (jeder
## Wurf an einem anderen Startziel) und Leiterbahn (stirbt ein Getroffener bald, startet aus ihm
## ein Kettenblitz). Der Takt der Dauerentladung steckt in Abklingzeit und Schaden
## (`AbilityStats`). Jeder Träger-Wurf ist ein ganzer Kettenblitz mit der vollen Gestalt der
## Talente; nur Ursprung, erstes Ziel und Schaden sind anders. Zustand eines Laufs.

## So oft sucht eine Blitzkugel ihre Gruppe neu (Millisekunden); die Suche zählt alle Paare.
const CROWD_REFRESH_MS: float = 500.0
## So viele Startziele merkt sich das Sturmgewitter, um sie nicht gleich wieder zu nehmen.
const REMEMBERED_STARTS: int = 2


## Ein Wurf eines Trägers: von wo, auf wen, mit welchem Anteil am Schaden.
class CarrierStrike:
	var origin: Vector2
	var target_id: String
	var damage_factor: float
	## Ein Wurf der Leiterbahn: Seine Getroffenen lösen nur mit Kaskade neue Leiterbahnen aus.
	var is_conductor: bool = false

	static func create(
		from: Vector2, first_target_id: String, factor: float, conductor: bool = false
	) -> CarrierStrike:
		var strike := CarrierStrike.new()
		strike.origin = from
		strike.target_id = first_target_id
		strike.damage_factor = factor
		strike.is_conductor = conductor
		return strike


var _balls: Array[Vector2] = []
var _ball_goals: Array[Vector2] = []
var _refresh_ms: float = 0.0
var _recent_starts: Array[String] = []
## Leiterbahn: Getroffene mit dem Zeitpunkt (ms im Lauf), bis zu dem ihr Tod zählt.
var _marked_until: Dictionary[String, float] = {}
var _conductor_times: Array[float] = []
var _now_ms: float = 0.0


## Ein Bild: Die Blitzkugeln wandern zu ihren Gruppen (Gruppen-Umkreis `radius_px` der
## Entwicklung); neue Kugeln entstehen bei der Figur.
func advance(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	evolution: SpellEvolutionEffect
) -> void:
	_now_ms += delta_ms
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.BALL_LIGHTNING:
		_balls.clear()
		return
	while _balls.size() < evolution.count:
		_balls.append(player_position)
		_ball_goals.append(player_position)
	_refresh_ms -= delta_ms
	if _refresh_ms <= 0.0:
		_refresh_ms = CROWD_REFRESH_MS
		_choose_goals(enemies, evolution.radius_px)
	var step := evolution.speed_px * delta_ms / 1000.0
	for index in _balls.size():
		_balls[index] = _balls[index].move_toward(_ball_goals[index], step)


## Wo die Blitzkugeln gerade sind (leer ohne).
func get_ball_positions() -> Array[Vector2]:
	return _balls.duplicate()


## Das Startziel des eigenen Wurfs: das geplante, mit Sturmgewitter das nächste, das nicht unter
## den letzten Startzielen war (gibt es keins, bleibt das geplante).
func choose_start_target(
	planned: TargetCandidate,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> TargetCandidate:
	var evolution := stats.spell_evolution
	if evolution == null or not evolution.spreads_targets:
		return planned
	var fresh: Array[TargetCandidate] = []
	for enemy in enemies:
		if not _recent_starts.has(enemy.id):
			fresh.append(enemy)
	var chosen := Targeting.find_nearest_target(origin, fresh, stats.range_px)
	if chosen == null:
		chosen = planned
	_recent_starts.append(chosen.id)
	if _recent_starts.size() > REMEMBERED_STARTS:
		_recent_starts.pop_front()
	return chosen


## Zweig (Zauberkarte, `ChainShape.extra_start_targets`): die weiteren Startziele eines Wurfs,
## die nächsten Gegner zu `origin` in Reichweite außer dem geplanten.
static func find_extra_start_targets(
	planned: TargetCandidate,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> Array[TargetCandidate]:
	var found: Array[TargetCandidate] = []
	var left: Array[TargetCandidate] = []
	for enemy in enemies:
		if enemy.id != planned.id:
			left.append(enemy)
	for _extra in stats.chain_shape.extra_start_targets:
		var next := Targeting.find_nearest_target(origin, left, stats.range_px)
		if next == null:
			break
		found.append(next)
		left.erase(next)
	return found


## Die Würfe der Blitzkugeln zu einem eigenen Wurf: je Kugel einer auf den nächsten Gegner.
func on_throw(
	stats: EffectiveAbilityStats, enemies: Array[TargetCandidate]
) -> Array[CarrierStrike]:
	var strikes: Array[CarrierStrike] = []
	var evolution := stats.spell_evolution
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.BALL_LIGHTNING:
		return strikes
	for ball in _balls:
		var target := Targeting.find_nearest_target(ball, enemies, stats.range_px)
		if target != null:
			strikes.append(CarrierStrike.create(ball, target.id, evolution.get_damage_factor()))
	return strikes


## Leiterbahn: merkt die Getroffenen eines Wurfs (`hit_ids`). Die Getroffenen einer Leiterbahn
## zählen nur mit Kaskade.
func note_struck(
	hit_ids: Array[String], evolution: SpellEvolutionEffect, by_conductor: bool
) -> void:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.CONDUCTOR:
		return
	if by_conductor and not evolution.cascades:
		return
	for hit_id in hit_ids:
		_marked_until[hit_id] = _now_ms + evolution.window_ms


## Leiterbahn: Aus jedem bald nach dem Treffer Gestorbenen startet ein Kettenblitz auf den nächsten
## lebenden Gegner, höchstens `max_per_second` je Sekunde.
func on_deaths(
	deaths: Array[EnemyDeath], enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[CarrierStrike]:
	var strikes: Array[CarrierStrike] = []
	var evolution := stats.spell_evolution
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.CONDUCTOR:
		return strikes
	while not _conductor_times.is_empty() and _conductor_times[0] <= _now_ms - 1000.0:
		_conductor_times.pop_front()
	for death in deaths:
		var is_marked: bool = _marked_until.get(death.enemy_id, -1.0) >= _now_ms
		_marked_until.erase(death.enemy_id)
		if not is_marked or _conductor_times.size() >= evolution.max_per_second:
			continue
		var target := _nearest_other(death, enemies, stats.range_px)
		if target == null:
			continue
		_conductor_times.append(_now_ms)
		strikes.append(
			CarrierStrike.create(death.position, target.id, evolution.get_damage_factor(), true)
		)
	return strikes


static func _nearest_other(
	death: EnemyDeath, enemies: Array[TargetCandidate], range_px: float
) -> TargetCandidate:
	var others: Array[TargetCandidate] = []
	for enemy in enemies:
		if enemy.id != death.enemy_id:
			others.append(enemy)
	return Targeting.find_nearest_target(death.position, others, range_px)


## Jede Kugel bekommt die größte Gruppe, die keine Kugel vor ihr schon hat.
func _choose_goals(enemies: Array[TargetCandidate], group_radius_px: float) -> void:
	var left: Array[TargetCandidate] = enemies.duplicate()
	for index in _balls.size():
		var center := Targeting.find_crowd_center(left, group_radius_px)
		if center == null:
			return
		_ball_goals[index] = center.position
		var rest: Array[TargetCandidate] = []
		for enemy in left:
			if enemy.position.distance_to(center.position) > group_radius_px:
				rest.append(enemy)
		left = rest
