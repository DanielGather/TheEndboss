class_name DamageRoll
extends RefCounted
## Das Ergebnis eines Schadenswurfs (`{ damage, isCrit }` in fireball.behavior.ts in TheIdle): wie
## viel Schaden ein Treffer macht und ob es ein Krit war. Nach `create` wird das Objekt nie
## verändert.

## Der Schaden dieses Treffers (bei einem Krit schon mit dem Faktor multipliziert).
var damage: float
## Ein kritischer Treffer?
var is_crit: bool


static func create(hit_damage: float, was_crit: bool) -> DamageRoll:
	var damage_roll := DamageRoll.new()
	damage_roll.damage = hit_damage
	damage_roll.is_crit = was_crit
	return damage_roll
