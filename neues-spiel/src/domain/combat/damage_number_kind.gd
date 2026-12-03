class_name DamageNumberKind
extends RefCounted
## Welche Schadenszahl-Art (Stil) ein Feuerball-Treffer im Boss-Kampf bekommt
## (`damageNumberKindForHit` in damageNumberKind.ts in TheIdle). Eine eigene, reine Funktion statt
## einer Bedingung in der Arena, damit die Regel "Krit sieht anders aus als ein normaler Treffer"
## ohne Szene testbar bleibt. Dazu die Arten des Dungeons (`normal`, `crit`, `player`, `heal` der
## Referenz, seit Phase 8b).

## Die Art der Zahl; der Stil dazu steht in der `DamageNumberConfig`.
enum Kind {
	## Ein normaler Treffer des Spielers im Boss-Kampf (`bossNormal`).
	BOSS_NORMAL,
	## Ein kritischer Treffer des Spielers im Boss-Kampf (`bossCrit`).
	BOSS_CRIT,
	## Ein normaler Treffer einer Fähigkeit an einem Gegner im Dungeon (`normal`).
	DUNGEON_NORMAL,
	## Ein kritischer Treffer im Dungeon (`crit`).
	DUNGEON_CRIT,
	## Schaden an der Figur im Dungeon (`player`).
	PLAYER_HIT,
	## Heilung der Figur durch Lebensraub im Dungeon (`heal`).
	HEAL,
	## Eine Heilung, die eine Heilungsreduktion gemindert hat (gedämpfte Farbe).
	HEAL_REDUCED,
	## Ein kurzer Hinweis über der Figur ("Geisterbrand: Heilung -50 %").
	HINT,
	## Ein Takt eines Brandes im Dungeon (Feuerball-Talent), kleiner und in Feuerfarbe.
	DUNGEON_BURN,
	## Ein normaler Treffer auf eine Schwäche des Gegners (PRD Elemente und Zustände 5.3): Zeichen „▲“.
	DUNGEON_WEAK,
	## Ein kritischer Treffer auf eine Schwäche: Krit-Stil mit Zeichen „▲“.
	DUNGEON_WEAK_CRIT,
	## Ein normaler Treffer auf eine Resistenz: Zeichen „▼“, gedämpfte Farbe.
	DUNGEON_RESISTED,
	## Ein kritischer Treffer auf eine Resistenz: Krit-Größe, Zeichen „▼“, gedämpfte Farbe.
	DUNGEON_RESISTED_CRIT,
}


## Die Art für einen Treffer: Nur das Krit-Merkmal entscheidet, nicht die Höhe des Schadens.
static func for_hit(damage_roll: DamageRoll) -> Kind:
	return Kind.BOSS_CRIT if damage_roll.is_crit else Kind.BOSS_NORMAL


## Die Art für einen Treffer einer Fähigkeit im Dungeon (`isCrit ? "crit" : "normal"` in
## `applyDamage`); ein Takt eines Brandes oder einer Pfütze hat seine eigene. Mit dem Elementfaktor
## des Treffers (über 1 = Schwäche, unter 1 = Resistenz) zeigt die Zahl, wie das Element ankam.
static func for_dungeon_hit(
	is_crit: bool, is_burn: bool = false, element_factor: float = 1.0
) -> Kind:
	if is_burn:
		return Kind.DUNGEON_BURN
	if element_factor > 1.0:
		return Kind.DUNGEON_WEAK_CRIT if is_crit else Kind.DUNGEON_WEAK
	if element_factor < 1.0:
		return Kind.DUNGEON_RESISTED_CRIT if is_crit else Kind.DUNGEON_RESISTED
	return Kind.DUNGEON_CRIT if is_crit else Kind.DUNGEON_NORMAL
