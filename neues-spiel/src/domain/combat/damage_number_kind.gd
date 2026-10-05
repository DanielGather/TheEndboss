class_name DamageNumberKind
extends RefCounted
## Welche Schadenszahl-Art (Stil) ein Feuerball-Treffer im Boss-Kampf bekommt
## (`damageNumberKindForHit` in damageNumberKind.ts in TheIdle). Eine eigene, reine Funktion statt
## einer Bedingung in der Arena, damit die Regel "Krit sieht anders aus als ein normaler Treffer"
## ohne Szene testbar bleibt. Die Referenz kennt dazu die Arten des Dungeons (`normal`, `crit`,
## `player`, `heal`); sie kommen mit Phase 8 dazu.

## Die Art der Zahl; der Stil dazu steht in der `DamageNumberConfig`.
enum Kind {
	## Ein normaler Treffer des Spielers im Boss-Kampf (`bossNormal`).
	BOSS_NORMAL,
	## Ein kritischer Treffer des Spielers im Boss-Kampf (`bossCrit`).
	BOSS_CRIT,
}


## Die Art für einen Treffer: Nur das Krit-Merkmal entscheidet, nicht die Höhe des Schadens.
static func for_hit(damage_roll: DamageRoll) -> Kind:
	return Kind.BOSS_CRIT if damage_roll.is_crit else Kind.BOSS_NORMAL
