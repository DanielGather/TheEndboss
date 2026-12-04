class_name AbilityTag
extends RefCounted
## Die Eigenschaften einer Fähigkeit, nach denen Upgrades sich richten (PRD Fähigkeiten-Upgrades
## 4.1): Ein Upgrade nennt Tags statt einer Fähigkeit, so läuft der Pool weiter, wenn die
## Start-Fähigkeit wechselt. Die Tags einer Fähigkeit sind ein Bitfeld (`@export_flags`), weil
## ein Array von Enum-Werten sich nicht zuverlässig in eine `.tres` speichern lässt. Die Werte
## sind Zweierpotenzen und müssen zu den Namen in `@export_flags` (`AbilityTraits`) passen.

enum Tag {
	PROJECTILE = 1,
	AREA = 2,
	FIRE = 4,
	AURA = 8,
	MOVEMENT = 16,
	## Elemente (PRD Elemente und Zustände 4.1); Feuer steht oben. Höchstens eins je Fähigkeit.
	FROST = 32,
	LIGHTNING = 64,
	## Springt von Gegner zu Gegner (Kettenblitz, PRD Kettenblitz/Pulsschlag 5.1).
	CHAIN = 128,
	## Ein Dauerstrahl, der trifft, solange er brennt (Glutstrahl, PRD Zauber, Auslöser, Runenwörter
	## 4.2).
	CHANNEL = 256,
	## Begleiter, die von selbst angreifen (Glutgeister, PRD Zauber, Auslöser, Runenwörter 4.3).
	COMPANION = 512,
	## Fallen, die liegen und bei Berührung zünden (Runenmine, PRD Zauber, Auslöser, Runenwörter
	## 4.4).
	TRAP = 1024,
}


## Ein Bitfeld aus diesen Tags.
static func to_mask(tags: Array[Tag]) -> int:
	var mask := 0
	for tag in tags:
		mask |= tag
	return mask


## Haben `mask` und `required_mask` mindestens ein Tag gemeinsam? Ein leeres `required_mask` (0)
## heißt "keine Voraussetzung" und trifft immer.
static func matches_any(mask: int, required_mask: int) -> bool:
	return required_mask == 0 or (mask & required_mask) != 0
