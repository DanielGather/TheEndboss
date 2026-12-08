class_name CardAreaHits
extends RefCounted
## Die Flächen-Karten (PRD Karten, Builds und Entwicklungen 7) an den Treffern der
## Zusatz-Fähigkeiten mit Fläche (Feuerwelle, Flammenmantel, Meteorschauer …):
## - Wirbelsog zieht jeden Getroffenen ein Stück zur Mitte der Fläche (`AbilityHit.area_center`).
## - Bebenecho wiederholt jeden Flächentreffer nach einer kurzen Zeit mit einem Anteil des
##   Schadens; die Wiederholung wiederholt sich nicht.
## Die Start-Zauber (Pulsschlag, Runenmine) ziehen selbst (`AreaShape.pull_px`), ihre Treffer
## bleiben hier unberührt. Zustand eines Laufs (die geplanten Wiederholungen).


## Eine geplante Wiederholung: der Treffer und die Zeit bis zu ihm.
class PendingEcho:
	extends RefCounted
	var hit: AbilityHit
	var remaining_ms: float


var _pending: Array[PendingEcho] = []


## Zieht die Getroffenen zur Mitte (`pull_px`) und plant die Wiederholungen (`echo_percent` %,
## nach `echo_delay_ms`). `enemies` sind die Ziele dieses Bildes (für die Lage der Getroffenen).
func shape(
	hits: Array[AbilityHit],
	enemies: Array[TargetCandidate],
	pull_px: float,
	echo_percent: float,
	echo_delay_ms: float
) -> void:
	var positions: Dictionary[String, Vector2] = {}
	if pull_px > 0.0:
		for enemy in enemies:
			positions[enemy.id] = enemy.position
	for hit in hits:
		if not hit.has_area_center or hit.is_card_reaction:
			continue
		if pull_px > 0.0 and positions.has(hit.target_id):
			var to_center: Vector2 = hit.area_center - positions[hit.target_id]
			hit.push += to_center.limit_length(pull_px)
		if echo_percent > 0.0 and hit.amount > 0.0:
			_plan_echo(hit, echo_percent, echo_delay_ms)


## Die Wiederholungen, die in diesem Bild fällig sind.
func advance(delta_ms: float) -> Array[AbilityHit]:
	var due: Array[AbilityHit] = []
	var waiting: Array[PendingEcho] = []
	for pending in _pending:
		pending.remaining_ms -= delta_ms
		if pending.remaining_ms <= 0.0:
			due.append(pending.hit)
		else:
			waiting.append(pending)
	_pending = waiting
	return due


## Wie viele Wiederholungen noch warten (für Tests).
func get_pending_count() -> int:
	return _pending.size()


func _plan_echo(hit: AbilityHit, echo_percent: float, delay_ms: float) -> void:
	var echo := AbilityHit.create(hit.target_id, hit.amount * echo_percent / 100.0, hit.is_crit)
	echo.element = hit.element
	echo.source_ability_id = hit.source_ability_id
	echo.meter_source = hit.meter_source
	echo.lifesteal_coefficient = hit.lifesteal_coefficient
	echo.is_card_reaction = true
	var pending := PendingEcho.new()
	pending.hit = echo
	pending.remaining_ms = delay_ms
	_pending.append(pending)
