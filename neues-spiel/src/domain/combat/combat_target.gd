class_name CombatTarget
extends RefCounted
## Ein Ziel, das der Feuerball der Spielfigur in diesem Frame treffen kann (PRD Seelenhirte,
## Abschnitt 6): eine Nummer, mit der der Boss den Treffer zuordnet, der Kreis und die Art. Ein
## Wertobjekt für einen Frame; der Boss baut die Liste jedes Mal neu (`BossCharacter.get_targets`).
## Nach `create` wird es nie verändert.

## Was für ein Ziel es ist.
enum Kind {
	## Der Boss selbst.
	BOSS,
	## Ein Diener des Boss (Opferseele, Schildträger).
	ADD,
	## Ein Seelenanker der Seelenernte.
	ANCHOR,
	## Die Wand des Knochengefängnisses.
	CAGE,
	## Das Glied der Kette des Todesgriffs (Deathknight).
	CHAIN,
	## Ein Siegel des Archivars.
	SEAL,
	## Ein Kristall des Archivars.
	CRYSTAL,
	## Eine Laterne des Archivars.
	LANTERN,
}

## Die Nummer des Ziels; der Boss ordnet damit den Treffer zu (`take_damage_on`).
var target_id: int
## Der Kreis des Ziels (Arena-Einheiten).
var hitbox: CircleHitbox
var kind: Kind


static func create(id: int, target_hitbox: CircleHitbox, target_kind: Kind) -> CombatTarget:
	var target := CombatTarget.new()
	target.target_id = id
	target.hitbox = target_hitbox
	target.kind = target_kind
	return target
