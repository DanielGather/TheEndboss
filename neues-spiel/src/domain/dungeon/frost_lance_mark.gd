class_name FrostLanceMark
extends RefCounted
## Was eine Frostlanze an ihren Treffern trägt (PRD Talentbäume der Zauber 7.1): die Talente ihres
## Baums, ob sie Frost ist, wie weit ihr Zersplittern reicht und der Stand dieser einen Lanze
## (erstes Ziel, Gegner, die die Reifbahn schon gekühlt hat, übrige Splitterkette). Alle Treffer
## einer Lanze und ihre Scherben teilen sich dieselbe Marke. Zustand eines Laufs.

var talents: FrostLanceTalents
## Ist die Lanze Frost? Mit Blitzwechsel nicht: Dann wirken die Frost-Talente nicht.
var is_frost: bool = true
## Umkreis ihres Zersplitterns (Config der Frostlanze), auch für Glaseis und Splitterkette.
var shatter_radius_px: float = 0.0
## Anteil ihres Zersplitterns (Config), auch für Bruchkante.
var shatter_share: float = 0.0
## Nachsetzen des Hauptzaubers; `null` = keines (gebundene Lanze, ohne Talent).
var follow_up: FrostLanceFollowUp = null
## Das erste Ziel dieser Lanze; leer = noch keins.
var first_target_id: String = ""
## Splitterkette: so viele Eingefrorene darf diese Lanze noch zersplittern.
var chain_shatters_left: int = 0
## Der Wurf mit seinen Grenzen (Kernsplitter, Frostkaskade); alle Lanzen eines Wurfs teilen ihn.
var cast: Cast = Cast.new()
## Eisspeer-Fächer: die Lanzen eines Geschosses (Polarwind); `null` = kein Fächer.
var fan: Fan = null
## Wände, Kristalle, Kaskaden und Eisgeburt der Geschosse; `null` = keiner (Treffer in Tests).
var ground: FrostLanceGround = null
## Eisgeburt: Ist das eine Lanze aus einem Toten (ohne Form, löst keine Eisgeburt aus)?
var is_birth: bool = false
## Polarwind: Lenkt diese Lanze schon zum nächsten Gegner?
var is_steered: bool = false
## Eisspeer-Fächer, nur Anzeige: Platz dieser Lanze im Fächer (-1 links bis 1 rechts, 0 Mitte); sie
## fliegt im Bogen zu dieser Seite und läuft im Ziel mit den anderen zusammen.
var fan_side: float = 0.0
## Reifbahn: Gegner, die diese Lanze schon gekühlt hat.
var _path_chilled: Dictionary[String, bool] = {}


## Ein Wurf der Frostlanze: seine Nummer und was er noch darf.
class Cast:
	var number: int = 0
	var core_shatters_left: int = 0
	var cascades_left: int = 0
	## Notfrost: Friert jede Lanze des Wurfs ihr erstes Ziel sofort ein?
	var freezes_first: bool = false


## Die Lanzen eines Fächers: Ist ihr Ziel zersplittert (Polarwind), steht hier seine Nummer.
class Fan:
	var released_target_id: String = ""
	## Nur Anzeige: so weit war das Ziel beim Wurf (dort laufen die Bögen zusammen); 0 = unbekannt.
	var reach_px: float = 0.0


static func create(lance_talents: FrostLanceTalents, frost: bool) -> FrostLanceMark:
	var mark := FrostLanceMark.new()
	mark.talents = lance_talents
	mark.is_frost = frost
	mark.chain_shatters_left = lance_talents.shatter_chain_max
	return mark


## Reifbahn: Hat diese Lanze den Gegner schon gekühlt? Danach ja.
func take_path_chill(enemy_id: String) -> bool:
	if _path_chilled.has(enemy_id):
		return false
	_path_chilled[enemy_id] = true
	return true


## Die Form dieser Lanze; eine Lanze der Eisgeburt hat keine.
func get_form() -> FrostLanceTalents.Form:
	return FrostLanceTalents.Form.NONE if is_birth else talents.form


## Splitterkette: Darf die Lanze noch einen Eingefrorenen zersplittern? Zählt ihn dann ab.
func take_chain_shatter() -> bool:
	if not is_frost or chain_shatters_left <= 0:
		return false
	chain_shatters_left -= 1
	return true
