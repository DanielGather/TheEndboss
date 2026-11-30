class_name CombatMechanic
extends RefCounted
## Die Mechaniken der Bosse und der Gegner im Dungeon, die die Figur treffen und denen man
## ausweichen kann (PRD Balancing-Simulation 2.2). Boss-Zustände und Gegner melden ihren Schaden je
## Mechanik an einen `PlayerHitFilter`; die Simulation würfelt damit das Ausweichen.
## Schadens-Checks (der Flächenzauber des Deathknight, das Ende der Seelenernte, der Berserker) sind
## keine Mechanik hier: Ihr Schaden ist tödlich und lässt sich nur mit genug Schaden abwenden.
## Die tödlichen Mechaniken des Archivars sind ausweichbar (Gedächtnis), deshalb stehen sie hier.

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
	## Schlag eines Nahkämpfers im Dungeon.
	ENEMY_MELEE,
	## Pfeil eines Schützen im Dungeon.
	ENEMY_ARROW,
	## Strahl eines Magiers im Dungeon (mit Geisterbrand).
	ENEMY_LASER,
	## Explosion eines Elite beim Tod (Affix).
	DEATH_EXPLOSION,
	## Sturmangriff des Deathknight.
	DK_CHARGE,
	## Todesgriff des Deathknight: Die Kette zieht die Figur zu ihm (garantiert); im Spiel nur mit
	## Blink oder durch Zerstören der Kette zu überstehen.
	DEATH_GRIP,
	## Frostnova um den Deathknight.
	FROST_NOVA,
	## Frostblitze des Deathknight, solange das Eis der Frostnova liegt.
	FROST_BOLT,
	## Runengeschoss des Archivars.
	ARCHIVIST_BOLT,
	## Welle der Runenfolge des Archivars (tödlich, mit dem richtigen Feld auszuweichen).
	RUNE_WAVE,
	## Zurückgeworfener Feuerball am Spiegelschild des Archivars.
	MIRROR_REFLECT,
	## Rückschlag nach einem Treffer auf ein falsches Siegel des Archivars.
	SEAL_BACKLASH,
	## Falscher Kristall oder verstrichene Zeit beim Zeichen des Archivars (tödlich).
	SIGIL_COLLAPSE,
	## Sturz in den Abgrund der zerbrechenden Arena des Archivars.
	FLOOR_FALL,
	## Seiten, Runen und Bücher im Flucht-Korridor des Archivars.
	CORRIDOR_PAGES,
	## Leere am linken Rand des Flucht-Korridors.
	CORRIDOR_VOID,
	## Suchstrahl im Labyrinth des Archivars.
	MAZE_BEAM,
	## Volltreffer des Schleimklumpens eines Spuckers im Dungeon (Seuchen-Ghul).
	SLIME_GLOB,
	## Giftpfütze eines Spuckers im Dungeon (je Takt).
	SLIME_PUDDLE,
}


## Wendet Blink diese Mechanik ab (durch die Feuerwand, aus dem Knochengefängnis, aus der Fessel des
## Todesgriffs)? Nur dafür setzt die Simulation Blink ein (PRD Balancing-Simulation 2.2); anderen
## weicht die Figur zu Fuß aus.
static func is_averted_by_blink(kind: Kind) -> bool:
	return kind == Kind.FIRE_WALL or kind == Kind.BONE_CAGE or kind == Kind.DEATH_GRIP
