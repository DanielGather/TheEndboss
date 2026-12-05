class_name ChainReaction
extends RefCounted
## Talent Kettenreaktion des Kettenblitzes (Rang 6, PRD Talentbäume der Zauber 5, nur im Dungeon):
## Stirbt ein Gegner, den ein Wurf getroffen hat, springt die Kette danach noch einmal weiter, vom
## Ende der Hauptkette zum nächsten noch nicht getroffenen Gegner im Sprung-Umkreis, höchstens
## `max_jumps` Mal je Wurf. Ob jemand gestorben ist, zeigt erst das Bild, nachdem der letzte Treffer
## des Wurfs gelandet ist (beim Wanderfunken nach dem letzten Sprung): Wer dann aus der Liste der
## Gegner fehlt, ist tot. Die Sprünge kommen in einem Bild, jeder vom vorigen aus, mit dem
## Sprung-Faktor des Wurfs und eigenem Krit-Wurf. Zustand eines Wurfs.

## Die Werte des Wurfs (Element, Zuschläge, Talente) für die Treffer der Sprünge.
var stats: EffectiveAbilityStats

var _struck_ids: Dictionary[String, bool] = {}
var _end_position: Vector2
var _end_id: String
var _damage: float
var _jump_factor: float
var _radius_px: float
var _max_jumps: int
var _roll: SpellCombatStats
var _rng: RandomNumberGenerator
## So lange wartet die Reaktion noch (ms); danach wertet das nächste Bild aus.
var _wait_ms: float
var _is_ready: bool = false
var _is_done: bool = false


## `struck_ids`: alle Gegner, die der Wurf getroffen hat. Die Hauptkette endete im Gegner
## `end_id` an `end_position` mit `end_damage` (vor Krit); jeder Sprung macht `jump_factor` des
## vorigen und sucht im Umkreis `jump_radius_px`. `wait_ms`: bis der letzte Treffer landet.
static func create(
	struck_ids: Array[String],
	end_id: String,
	end_position: Vector2,
	end_damage: float,
	jump_factor: float,
	jump_radius_px: float,
	max_jumps: int,
	roll: SpellCombatStats,
	wait_ms: float,
	rng: RandomNumberGenerator
) -> ChainReaction:
	var reaction := ChainReaction.new()
	for struck_id in struck_ids:
		reaction._struck_ids[struck_id] = true
	reaction._end_id = end_id
	reaction._end_position = end_position
	reaction._damage = end_damage
	reaction._jump_factor = jump_factor
	reaction._radius_px = jump_radius_px
	reaction._max_jumps = max_jumps
	reaction._roll = roll
	reaction._wait_ms = wait_ms
	reaction._is_ready = wait_ms <= 0.0
	reaction._rng = rng
	return reaction


func is_done() -> bool:
	return _is_done


## Wo die Reaktion anfängt: am Ende der Hauptkette (für die Optik).
func get_start_position() -> Vector2:
	return _end_position


## Ein Bild: Ist der Wurf ganz gelandet (im Bild davor), zählt es die Toten unter den Getroffenen
## und gibt die Sprünge zurück (Index in `enemies` und Schaden); sonst nichts.
func advance(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[SpellImpact]:
	var jumps: Array[SpellImpact] = []
	if _is_done:
		return jumps
	if not _is_ready:
		_wait_ms -= delta_ms
		_is_ready = _wait_ms <= 0.0
		return jumps
	_is_done = true
	var alive: Dictionary[String, int] = {}
	for index in enemies.size():
		alive[enemies[index].id] = index
	var dead := 0
	for struck_id in _struck_ids:
		if not alive.has(struck_id):
			dead += 1
	var from_position := _end_position
	var from_radius := enemies[alive[_end_id]].radius if alive.has(_end_id) else 0.0
	for _jump in mini(dead, _max_jumps):
		var next := _find_next(from_position, from_radius, enemies)
		if next < 0:
			break
		_damage *= _jump_factor
		var link_stats := SpellCombatStats.create(
			_damage, _roll.crit_chance, _roll.crit_damage, 0.0
		)
		var roll := FireballDamage.roll_fireball_damage(link_stats, _rng)
		jumps.append(SpellImpact.create(next, enemies[next].position, roll))
		_struck_ids[enemies[next].id] = true
		from_position = enemies[next].position
		from_radius = enemies[next].radius
	return jumps


## Der nächste noch nicht getroffene Gegner, dessen Kreis höchstens `_radius_px` vom Kreis um
## `from_position` entfernt ist, oder -1.
func _find_next(from_position: Vector2, from_radius: float, enemies: Array[TargetCandidate]) -> int:
	var next := -1
	var next_gap := INF
	for index in enemies.size():
		var enemy := enemies[index]
		if _struck_ids.has(enemy.id):
			continue
		var gap := from_position.distance_to(enemy.position) - from_radius - enemy.radius
		if gap <= _radius_px and gap < next_gap:
			next_gap = gap
			next = index
	return next
