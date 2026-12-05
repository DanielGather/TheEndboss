class_name ChainLateStrikes
extends RefCounted
## Die Optik der Kettenblitz-Sprünge, die nach dem Wurf landen (PRD Talentbäume der Zauber 8,
## Etappe 7): die Sprünge des Wanderfunkens (je Ast der Kette einer, jeder vom vorigen Einschlag
## zum Gegner, wo er beim Landen steht; ist er tot, fällt das Glied weg) und die Sprünge der
## Kettenreaktion. Was in einem Bild landet, steht danach in `get_strikes` (je Bild neu). Die
## Explosionen am Ende eines Wanderfunkens (Kugelblitz) kommen mit seinem letzten Sprung. Nur für
## die Anzeige: Die Treffer selbst laufen über `ChainTwitches` und `ChainReaction`. Zustand
## eines Laufs.


## Was die Optik in einem Bild zeigt: von `origin` durch die Einschläge (wie ein Wurf).
class Strike:
	extends RefCounted
	var origin: Vector2
	var impacts: Array[SpellImpact] = []


## Ein Ast eines Wanderfunkens: wo er gerade ist und welche Glieder noch warten.
class Trail:
	extends RefCounted
	var from: Vector2
	var links: Array[SpellImpact] = []
	var target_ids: Array[String] = []
	var remaining_ms: Array[float] = []
	## Explosionen, die mit dem letzten Glied kommen.
	var marks: Array[SpellImpact] = []


var _trails: Array[Trail] = []
var _strikes: Array[Strike] = []


## Merkt sich die Glieder eines Wurfs, die später landen (`SpellImpact.delay_ms` größer als 0),
## je Ast (ein Glied ohne Wartezeit beginnt einen); `target_ids` je Glied, `marks` kommen mit
## dem letzten Glied des letzten Asts.
func add_cast(
	links: Array[SpellImpact], target_ids: Array[String], marks: Array[SpellImpact]
) -> void:
	var trail: Trail = null
	var added: Array[Trail] = []
	for index in links.size():
		var link := links[index]
		if link.delay_ms <= 0.0:
			trail = Trail.new()
			trail.from = link.position
			added.append(trail)
			continue
		if trail == null:
			continue
		trail.links.append(link)
		trail.target_ids.append(target_ids[index])
		trail.remaining_ms.append(link.delay_ms)
	var waiting := added.filter(
		func(added_trail: Trail) -> bool: return not added_trail.links.is_empty()
	)
	if waiting.is_empty():
		return
	(waiting[-1] as Trail).marks = marks
	for waiting_trail: Trail in waiting:
		_trails.append(waiting_trail)


## Ein Bild: Was jetzt landet, steht danach in `get_strikes` (die des vorigen Bilds sind weg).
func advance(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	_strikes.clear()
	if _trails.is_empty():
		return
	var alive: Dictionary[String, int] = {}
	for index in enemies.size():
		alive[enemies[index].id] = index
	var still_running: Array[Trail] = []
	for trail in _trails:
		var strike := _advance_trail(trail, delta_ms, alive, enemies)
		if not strike.impacts.is_empty():
			_strikes.append(strike)
		if not trail.links.is_empty():
			still_running.append(trail)
	_trails = still_running


## Sprünge, die in diesem Bild außerhalb eines Asts landen (Kettenreaktion vom Ende der Kette).
func add_strike(origin: Vector2, impacts: Array[SpellImpact]) -> void:
	if impacts.is_empty():
		return
	var strike := Strike.new()
	strike.origin = origin
	strike.impacts = impacts
	_strikes.append(strike)


## Was in diesem Bild gelandet ist.
func get_strikes() -> Array[Strike]:
	return _strikes


func _advance_trail(
	trail: Trail, delta_ms: float, alive: Dictionary[String, int], enemies: Array[TargetCandidate]
) -> Strike:
	var strike := Strike.new()
	strike.origin = trail.from
	var links: Array[SpellImpact] = []
	var target_ids: Array[String] = []
	var remaining: Array[float] = []
	for index in trail.links.size():
		var left_ms := trail.remaining_ms[index] - delta_ms
		if left_ms > 0.0:
			links.append(trail.links[index])
			target_ids.append(trail.target_ids[index])
			remaining.append(left_ms)
			continue
		if not alive.has(trail.target_ids[index]):
			continue
		var enemy_index := alive[trail.target_ids[index]]
		var position := enemies[enemy_index].position
		strike.impacts.append(
			SpellImpact.create(enemy_index, position, trail.links[index].damage_roll)
		)
		trail.from = position
	trail.links = links
	trail.target_ids = target_ids
	trail.remaining_ms = remaining
	if trail.links.is_empty():
		strike.impacts.append_array(trail.marks)
	return strike
