class_name SoulAnchor
extends RefCounted
## Ein Seelenanker der Seelenernte (PRD Boss3_Seelenhirte, Abschnitt 3.4): unbeweglich, mit Leben
## und eigenem Seelenblitz (`bolts`). Fokus-Regel: Wird er `anchor_regen_delay_s` lang nicht
## getroffen, heilt er sich vollständig. Ein zerstörter Anker schießt nicht mehr; seine Blitze in
## der Luft fliegen aus. Zustand eines Echtzeit-Laufs; die `SoulHarvest` führt ihn.

## Nummer des Ankers (zugleich seine Ziel-Nummer).
var id: int
var position: Vector2
var hp: float
var max_hp: float
## Millisekunden seit dem letzten Treffer (beim Erscheinen 0).
var ms_since_hit: float = 0.0
var is_destroyed: bool = false
## Der Seelenblitz dieses Ankers.
var bolts: ArcaneOrbAbility


static func create(
	anchor_id: int, anchor_position: Vector2, anchor_hp: float, bolt_config: WarlockArcaneOrbConfig
) -> SoulAnchor:
	assert(anchor_hp > 0.0, "Ein Anker hat Leben: %f" % anchor_hp)
	var anchor := SoulAnchor.new()
	anchor.id = anchor_id
	anchor.position = anchor_position
	anchor.hp = anchor_hp
	anchor.max_hp = anchor_hp
	anchor.bolts = ArcaneOrbAbility.create(bolt_config)
	return anchor
