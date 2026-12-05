class_name EmberSpiritsPicture
extends RefCounted
## Was die Anzeige der Glutgeister von ihren Formen wissen muss (PRD Talentbäume der Zauber 8,
## Etappe 13b), je Bild aus dem Zauber und seinen Werten: die Form (der Koloss ist groß und
## stampft im Umkreis seines Stoßes), die fliegenden Glutkugeln der Irrlichter und die kleinen
## Irrlichter der Lichterbrut. Die Geister des Geisterschwarms kennt die Anzeige aus dem
## `EmberSpiritPack`. Nur Anzeige.

## Die Form (Geisterschwarm, Koloss, Irrlichter) oder keine.
var form: EmberSpiritsTalents.Form = EmberSpiritsTalents.Form.NONE
## Koloss: der Umkreis seines Stoßes (mit dem Wirkungsbereich); 0 ohne Koloss.
var colossus_radius_px: float = 0.0
## Irrlichter: wo die Glutkugeln fliegen und wohin.
var orb_positions: PackedVector2Array = PackedVector2Array()
var orb_directions: PackedVector2Array = PackedVector2Array()
## Lichterbrut: wo die kleinen Irrlichter stehen.
var wisp_positions: PackedVector2Array = PackedVector2Array()


## Das Bild der Geister `spell` mit den Werten `stats` dieses Bilds.
static func create(
	spell: EmberSpiritsStartSpell, stats: EffectiveAbilityStats
) -> EmberSpiritsPicture:
	var picture := EmberSpiritsPicture.new()
	var talents := stats.spirit_talents
	picture.form = talents.form
	if talents.form == EmberSpiritsTalents.Form.COLOSSUS:
		picture.colossus_radius_px = talents.colossus_radius_px * stats.area_factor
	var orbs := spell.get_orbs()
	picture.orb_positions = orbs.get_orb_positions()
	picture.orb_directions = orbs.get_orb_directions()
	picture.wisp_positions = orbs.get_wisp_positions()
	return picture
