class_name SpellImpact
extends RefCounted
## Ein Einschlag eines Zaubers ohne Flug im Boss-Kampf (PRD Kettenblitz/Pulsschlag 4.3, "Wurf
## ohne Flug"): welches Ziel (Index in der Liste, die dem Wurf übergeben wurde), wo es getroffen
## wurde und mit welchem Wurf. Beim Kettenblitz ist jedes Glied einer (der erste Einschlag, jeder
## Sprung und jeder erneute Einschlag im selben Ziel, jeder mit eigenem Krit; die Punkte in ihrer
## Reihenfolge sind der Weg des Blitzes), beim Pulsschlag jedes Ziel im Puls. Nach `create` nie
## verändert.

## Index des getroffenen Ziels in der übergebenen Liste.
var target_index: int
## Wo das Ziel getroffen wurde (Kettenblitz: seine Mitte bzw. sein Rand, an der Käfigwand der Punkt
## auf der Wand).
var position: Vector2
var damage_roll: DamageRoll
## Ist das ein erneuter Einschlag im selben Ziel (Kettenblitz im Boss-Kampf, kein neues Sprungziel)?
## Er zählt als Effekt-Treffer.
var is_repeat: bool
## Kommt der Blitz vom ersten Einschlag statt vom vorigen Glied (eine Gabel der Rune Gabelblitz)?
var from_first: bool = false
## Gehört der Einschlag zu einer Explosion (Runenwort Kugelblitz)? Dann ihr Umkreis (größer als 0)
## und ihre Mitte; die Optik zeichnet dort eine Blitzkugel statt eines Glieds.
var blast_radius_px: float = 0.0
var blast_center: Vector2 = Vector2.ZERO
## So viel später landet das Glied (Wanderfunke, nur im Dungeon); die Optik zeichnet es erst dann.
var delay_ms: float = 0.0
## Eine Gewitterwand (Kettenblitz-Talent): Breite der Linie (größer als 0) von `wall_from` bis
## `position`; die Optik zeichnet dort eine Linie statt eines Glieds.
var wall_from: Vector2 = Vector2.ZERO
var wall_width_px: float = 0.0


static func create(
	index: int, hit_position: Vector2, roll: DamageRoll, repeated: bool = false
) -> SpellImpact:
	var impact := SpellImpact.new()
	impact.target_index = index
	impact.position = hit_position
	impact.damage_roll = roll
	impact.is_repeat = repeated
	return impact


## Gibt allen Einschlägen, deren Wurf noch keine Meter-Quelle hat, die Quelle `source`
## (Damage-Meter) und gibt sie zurück; Einschläge mit eigenem Teil (Kugelblitz, Explosion, …)
## behalten ihn.
static func claim_meter_all(
	impacts: Array[SpellImpact], source: DamageMeterSource
) -> Array[SpellImpact]:
	for impact in impacts:
		if impact.damage_roll.meter_source == null:
			impact.damage_roll.meter_source = source
	return impacts
