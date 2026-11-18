class_name BossMechanic
extends RefCounted
## Die Mechaniken der Bosse, die die Figur treffen und denen man ausweichen kann (PRD
## Balancing-Simulation 2.2). Die Boss-Zustände melden ihren Schaden je Mechanik an einen
## `PlayerHitFilter`; die Simulation würfelt damit das Ausweichen. Schadens-Checks (der
## Flächenzauber des Deathknight, das Ende der Seelenernte, der Berserker) sind keine Mechanik
## hier: Ihr Schaden ist tödlich und lässt sich nur mit genug Schaden abwenden.

enum Kind {
	## Berührung des Bosses oder eines Schildträgers (alle Bosse).
	CONTACT,
	## Arkankugel des Warlocks.
	ARCANE_ORB,
	## Feuerwand des Warlocks (Ausweichen nur mit Blink durch die Wand).
	FIRE_WALL,
	## Strahlenkreuz des Warlocks.
	ROTATING_BEAMS,
	## Knochenspeere des Seelenhirten.
	BONE_SPEAR,
	## Grabfeld des Seelenhirten.
	GRAVE_FIELD,
	## Einschlag des Knochengefängnisses.
	BONE_CAGE,
	## Seelenflut des Seelenhirten.
	SOUL_FLOOD,
	## Seelenblitze der Anker in der Seelenernte.
	ANCHOR_BOLT,
}


## Lässt sich dieser Mechanik nur mit Blink ausweichen? (Feuerwand: „Ausweichen geht nur mit Blink
## durch die Wand“, PRD Warlock-Mechaniken.)
static func needs_blink(kind: Kind) -> bool:
	return kind == Kind.FIRE_WALL
