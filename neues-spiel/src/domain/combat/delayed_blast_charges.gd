class_name DelayedBlastCharges
extends RefCounted
## Die steckenden Geschosse der Rune Zeitzünder (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4),
## im Dungeon (`DungeonFireballShots`) und im Boss-Kampf (`BossFireballVolley`) gleich: Ein
## Geschoss, das sein erstes Ziel trifft, bleibt an dieser Stelle des Ziels stecken, wandert mit ihm
## und explodiert nach der Verzögerung seines `ProjectileCourse`. Ist das Ziel inzwischen weg
## (tot), bleibt die Ladung, wo es zuletzt war. Wen die Explosion trifft, entscheidet der Aufrufer.
## Das Ziel ist über seinen Schlüssel gemerkt (`TargetCandidate.id` bzw. `CombatTarget.target_id`
## als Text), nie über eine Stelle in einer Liste. Zustand eines Laufs bzw. Kampfs.

var _charges: Array[Charge] = []


## Ein steckendes Geschoss.
class Charge:
	extends RefCounted
	## Das Ziel, in dem es steckt (Schlüssel).
	var target_key: String
	## Wo es steckt, relativ zur Mitte des Ziels.
	var offset: Vector2
	## Wo es gerade ist.
	var position: Vector2
	var remaining_ms: float
	## Der Schaden seiner Explosion an jedem Ziel (mit dem Krit des Geschosses).
	var damage_roll: DamageRoll
	var radius_px: float
	## Das Geschoss (Element, Zusatzboni, Lebensraub, Zwilling).
	var flight: FireballFlight


## `flight` bleibt bei seiner jetzigen Stelle im Ziel `target_key` (Mitte `target_center`) stecken;
## seine Explosion macht `damage` (Prozent und Krit schon eingerechnet).
func add(flight: FireballFlight, target_key: String, target_center: Vector2, damage: float) -> void:
	var charge := Charge.new()
	charge.target_key = target_key
	charge.offset = flight.position - target_center
	charge.position = flight.position
	charge.remaining_ms = flight.rune_course.delayed_blast_ms
	charge.damage_roll = DamageRoll.create(damage, flight.damage_roll.is_crit)
	charge.damage_roll.meter_source = DamageMeterSource.part_of(
		flight.damage_roll.meter_source, DamageMeterSource.PART_DELAYED_BLAST
	)
	charge.radius_px = flight.rune_course.delayed_blast_radius_px
	charge.flight = flight
	_charges.append(charge)


func is_empty() -> bool:
	return _charges.is_empty()


## Ein Bild: Jede Ladung wandert mit ihrem Ziel (Mitten je Schlüssel in `centers`) und läuft ab.
## Gibt die zurück, die jetzt explodieren.
func advance(delta_ms: float, centers: Dictionary[String, Vector2]) -> Array[Charge]:
	var due: Array[Charge] = []
	var waiting: Array[Charge] = []
	for charge in _charges:
		if centers.has(charge.target_key):
			charge.position = centers[charge.target_key] + charge.offset
		charge.remaining_ms -= delta_ms
		if charge.remaining_ms <= 0.0:
			due.append(charge)
		else:
			waiting.append(charge)
	_charges = waiting
	return due


## Die Ladungen, die gerade stecken (für die Anzeige).
func get_charges() -> Array[Charge]:
	return _charges
