class_name ChainLightningLink
extends RefCounted
## Ein Glied eines Kettenblitzes (PRD Kettenblitz/Pulsschlag 5.1): welches Ziel (Index in der Liste,
## die der Kette übergeben wurde), wo es getroffen wurde und mit welchem Wurf. Der erste Einschlag,
## jeder Sprung und jeder erneute Einschlag im selben Ziel ist ein eigener Treffer mit eigenem Krit.
## Die Punkte in ihrer Reihenfolge sind der Weg des Blitzes (für die Anzeige). Nach `create` nie
## verändert.

## Index des getroffenen Ziels in der übergebenen Liste.
var target_index: int
## Wo das Ziel getroffen wurde (seine Mitte, an der Käfigwand der Punkt auf der Wand).
var position: Vector2
var damage_roll: DamageRoll
## Ist das ein erneuter Einschlag im selben Ziel (Boss-Kampf, kein neues Sprungziel)?
var is_repeat: bool


static func create(
	index: int, hit_position: Vector2, roll: DamageRoll, repeated: bool = false
) -> ChainLightningLink:
	var link := ChainLightningLink.new()
	link.target_index = index
	link.position = hit_position
	link.damage_roll = roll
	link.is_repeat = repeated
	return link
