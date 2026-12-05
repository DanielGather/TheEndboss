class_name RuneMinePicture
extends RefCounted
## Was die Anzeige der Runenmine von ihren Talenten wissen muss (PRD Talentbäume der Zauber 8,
## Etappe 13b), je Bild aus `RuneMineStartSpell.get_picture`: die Form, der Umkreis der Lockrune,
## die Zündschnur der Zeitbombe samt Pechfalle und die Ringe, die gerade bannen (Glyphenbann).
## Springende Minen und die kleinen Minen des Glyphenkreises kennt die Anzeige an der Mine
## (`RuneMineTalentState`, `RuneMine.group`). Nur Anzeige.

## Die Form (Springmine, Glyphenkreis, Zeitbombe) oder keine.
var form: RuneMineTalents.Form = RuneMineTalents.Form.NONE
## Lockrune: so weit locken scharfe Minen; 0 = ohne.
var lure_radius_px: float = 0.0
## Zeitbombe: so lange nach dem Legen zündet sie; 0 = keine Zeitbombe.
var bomb_fuse_ms: float = 0.0
## Pechfalle: Ist der Umkreis tickender Zeitbomben zäh?
var has_tar: bool = false
## Glyphenbann: die Mitten der Ringe, die gerade bannen, und der Umkreis ihres Banns.
var ban_centers: PackedVector2Array = PackedVector2Array()
var ban_radius_px: float = 0.0


## Das Bild mit den Talenten `talents` und den Mitten der Ringe `ring_centers`.
static func create(talents: RuneMineTalents, ring_centers: PackedVector2Array) -> RuneMinePicture:
	var picture := RuneMinePicture.new()
	picture.form = talents.form
	picture.lure_radius_px = talents.lure_radius_px
	var is_bomb := talents.form == RuneMineTalents.Form.TIME_BOMB
	picture.bomb_fuse_ms = talents.bomb_fuse_ms if is_bomb else 0.0
	picture.has_tar = is_bomb and talents.tar_slow_percent > 0.0
	if talents.ban_max_ms > 0.0:
		picture.ban_centers = ring_centers
		picture.ban_radius_px = talents.ring_distance_px
	return picture
