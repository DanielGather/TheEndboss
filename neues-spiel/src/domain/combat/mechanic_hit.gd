class_name MechanicHit
extends RefCounted
## Ein Treffer eines Bosses mit Prozent-Schaden oder ein tödlicher (PRD Boss4_Archivar, Abschnitte 4
## und 6.4). Am Funkenschild und am Schadensfaktor der Stufe geht er vorbei, ein tödlicher auch an
## Phönixfeder und Unverwundbarkeit. Nach der Erzeugung wird er nie verändert.

## Anteil des maximalen Lebens oder Leben auf 0.
enum Kind { PERCENT, LETHAL }

## Welche Mechanik trifft (für die Simulation); ohne Bedeutung, wenn `is_dodgeable` falsch ist.
var mechanic: CombatMechanic.Kind
var kind: Kind
## Anteil des maximalen Lebens (0 bis 1); bei einem tödlichen Treffer 1.
var percent_of_max_hp: float
## Trifft er auch eine unverwundbare Figur?
var ignores_invulnerability: bool
## Kann man ausweichen? Ein Schadens-Check wie die Wut ist keine Mechanik (`CombatMechanic`).
var is_dodgeable: bool
## So lange (Millisekunden) ist die Figur danach unverwundbar; 0 = gar nicht.
var invulnerability_after_ms: float = 0.0


## Ein Treffer, der diesen Anteil des maximalen Lebens kostet.
static func percent(
	hit_mechanic: CombatMechanic.Kind, share: float, ignores: bool = false
) -> MechanicHit:
	assert(share > 0.0 and share <= 1.0, "Der Anteil liegt über 0 und höchstens bei 1.")
	return _create(hit_mechanic, Kind.PERCENT, share, ignores, true)


## Ein Treffer, nach dem die Figur kurz unverwundbar ist.
static func percent_then_invulnerable(
	hit_mechanic: CombatMechanic.Kind, share: float, after_ms: float, ignores: bool = false
) -> MechanicHit:
	var hit := percent(hit_mechanic, share, ignores)
	hit.invulnerability_after_ms = after_ms
	return hit


## Ein tödlicher Treffer einer Mechanik.
static func lethal(hit_mechanic: CombatMechanic.Kind) -> MechanicHit:
	return _create(hit_mechanic, Kind.LETHAL, 1.0, true, true)


## Ein tödlicher Schadens-Check, dem niemand ausweicht (die Wut).
static func damage_check() -> MechanicHit:
	return _create(CombatMechanic.Kind.CONTACT, Kind.LETHAL, 1.0, true, false)


## Kommt der Treffer am Filter der Simulation vorbei (`null` = im Spiel, immer)?
func passes(hit_filter: PlayerHitFilter) -> bool:
	if hit_filter == null or not is_dodgeable:
		return true
	return hit_filter.filter(mechanic, percent_of_max_hp) > 0.0


## Zieht der Figur das Leben ab. `false`, wenn sie tot ist oder ihre Unverwundbarkeit schützt.
## Ein Anteil des Lebens trifft zuerst die Barriere, ein tödlicher Treffer geht an ihr vorbei. Der
## Anteil rechnet vom Leben vor Geisterhaut (`unconverted_max_hp`), sonst träfe er sie kaum.
func apply_to(vitals: PlayerVitals) -> bool:
	if not vitals.is_alive():
		return false
	if vitals.is_invulnerable() and not ignores_invulnerability:
		return false
	if kind == Kind.LETHAL:
		vitals.take_lethal_damage()
	else:
		vitals.take_damage(vitals.unconverted_max_hp * percent_of_max_hp)
	vitals.grant_invulnerability(invulnerability_after_ms)
	return true


static func _create(
	hit_mechanic: CombatMechanic.Kind, hit_kind: Kind, share: float, ignores: bool, can_dodge: bool
) -> MechanicHit:
	var hit := MechanicHit.new()
	hit.mechanic = hit_mechanic
	hit.kind = hit_kind
	hit.percent_of_max_hp = share
	hit.ignores_invulnerability = ignores
	hit.is_dodgeable = can_dodge
	return hit
