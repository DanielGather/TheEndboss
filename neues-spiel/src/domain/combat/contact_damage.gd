class_name ContactDamage
extends RefCounted
## Der Kontaktschaden eines Boss (`updateContactDamage` in BossGame.ts in TheIdle): Berührt der
## Kreis des Boss den Kreis der Figur (Abstand der Mitten <= Radius des Boss plus Radius der Figur)
## und ist die Figur nicht unverwundbar, bekommt sie Schaden und wird kurz unverwundbar. Reine
## Kreis-Mathematik (Regel 10), die Entscheidung liegt hier; Schaden und Unverwundbarkeit wendet die
## Arena an (`PlayerCombatConfig.contact_damage`, `contact_invulnerability_s`).
##
## Nur der Kontaktschaden achtet auf die Unverwundbarkeit; die Angriffe des Warlock (Arkankugel,
## Feuerwand, Strahlenkreuz) treffen die Figur auch dann, wie in der Referenz
## (`applyDamageToPlayer` ohne Prüfung).


## Berühren sich die beiden Kreise? Genau auf der Summe der Radien zählt als Berührung.
static func is_touching(boss: CircleHitbox, player: CircleHitbox) -> bool:
	return boss.center.distance_to(player.center) <= boss.radius + player.radius


## Bekommt die Figur jetzt Kontaktschaden? Ja, wenn sie den Boss berührt und nicht unverwundbar ist.
static func is_hit(boss: CircleHitbox, player: CircleHitbox, is_player_invulnerable: bool) -> bool:
	if is_player_invulnerable:
		return false
	return is_touching(boss, player)
