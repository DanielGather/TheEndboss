class_name CombatMechanic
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
	## Feuerwand des Warlocks (im Spiel nur mit Blink durch die Wand zu überstehen).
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


## Wendet Blink diese Mechanik ab (durch die Feuerwand, aus dem Knochengefängnis)? Nur dafür setzt
## die Simulation Blink ein (PRD Balancing-Simulation 2.2); anderen weicht die Figur zu Fuß aus.
static func is_averted_by_blink(kind: Kind) -> bool:
	return kind == Kind.FIRE_WALL or kind == Kind.BONE_CAGE
