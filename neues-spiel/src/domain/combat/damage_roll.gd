class_name DamageRoll
extends RefCounted
## Das Ergebnis eines Schadenswurfs (`{ damage, isCrit }` in fireball.behavior.ts in TheIdle): wie
## viel Schaden ein Treffer macht und ob es ein Krit war. Nach `create` wird das Objekt nie
## verändert.

## Der Schaden dieses Treffers (bei einem Krit schon mit dem Faktor multipliziert).
var damage: float
## Ein kritischer Treffer?
var is_crit: bool
## Ein Takt eines Kanals (Glutstrahl), der für Auslöser je Treffer nicht zählt (Zusatzboni
## verderbter Runen, Krit-Glut, Schmelzpunkt; Nachbesserung 2 zum PRD Zauber, Auslöser,
## Runenwörter): Je Wurf (Sekunde) zählt nur ein Takt. Schaden, Lebensraub und Zustände wirken.
var is_minor_tick: bool = false
## Runenwort Wintergrab: so viel füllt der Treffer die Frostleiste zusätzlich zu seinem Schaden
## (Punkte bis 100; 0 = nichts).
var chill_fill: float = 0.0
## Zeile und Teil im Damage-Meter (PRD Damage-Meter A1); nur Statistik, keine Spielmechanik liest
## es. `null` = nicht zugeordnet, zählt als „Sonstiges“.
var meter_source: DamageMeterSource = null


static func create(hit_damage: float, was_crit: bool) -> DamageRoll:
	var damage_roll := DamageRoll.new()
	damage_roll.damage = hit_damage
	damage_roll.is_crit = was_crit
	return damage_roll


## Derselbe Wurf als Takt, der für Auslöser je Treffer nicht zählt (`is_minor_tick`).
func as_minor_tick() -> DamageRoll:
	var minor := DamageRoll.create(damage, is_crit)
	minor.is_minor_tick = true
	minor.chill_fill = chill_fill
	minor.meter_source = meter_source
	return minor


## Derselbe Wurf mit anderem Schaden; Krit, `is_minor_tick`, `chill_fill` und `meter_source`
## bleiben.
func with_damage(new_damage: float) -> DamageRoll:
	var changed := DamageRoll.create(new_damage, is_crit)
	changed.is_minor_tick = is_minor_tick
	changed.chill_fill = chill_fill
	changed.meter_source = meter_source
	return changed
