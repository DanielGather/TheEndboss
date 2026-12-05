class_name EmberSpiritsTalents
extends RefCounted
## Die Sonderverhalten der Glutgeister-Talente (PRD Talentbäume der Zauber 7.3, nur im Dungeon),
## aufsummiert wie die übrigen Effekte (`AbilityEffectTally.spirit_talents`) und mit den Werten an
## die Glutgeister gegeben (`EffectiveAbilityStats.spirit_talents`). Nur während des Aufsummierens
## verändert; ohne Talent stehen alle Werte auf 0 (= aus). Der `EmberSpiritsStartSpell` wertet sie
## aus, die Zeit der Geister zählt das `EmberSpiritPack`, die Kugeln der Irrlichter die
## `EmberSpiritOrbs`.
##
## - Langlebig: Geister leben länger (proportional, auch mit Opferglut und ausgelöst).
## - Jagdfieber, Weiterjagen: Kills eines Stoßes ziehen den Takt vor bzw. jagen weiter.
## - Brandopfer, Trauerglut: Stöße kosten Lebenszeit für mehr Schaden; Erlöschen stärkt die übrigen.
## - Schutzgeist, Geisterwacht (nur am Hauptzauber): Stöße nahe der Figur stoßen weg; je Geist
##   weniger Schaden an der Figur.
## - Formen des vierten Rangs (`form`): Geisterschwarm (Kills rufen Geister auf Zeit), Koloss (ein
##   großer Geist mit dem Schaden aller) und Irrlichter (Kugeln statt Stöße), mit Vertiefungen
##   (Übermacht, Stampfen, Zwielicht) und Meisterkarten (Funkenmeer, Titan, Lichterbrut).
## - Sammelgeister, Feuertaufe, Glutfährte; Geistersprung und Letztes Geleit (nur am Hauptzauber).

## Die Form des vierten Rangs (eine Wahl; ohne Talent `NONE`).
enum Form { NONE, SWARM, COLOSSUS, WISPS }

## Langlebig: so viel Prozent länger leben die Geister, additiv.
var lifetime_bonus_percent: float = 0.0
## Jagdfieber: Tötet ein Stoß sein Ziel, kommt der nächste Angriffstakt um so viel Prozent des Takts
## früher (einmal je Takt; 0 = ohne).
var hunt_speedup_percent: float = 0.0
## Brandopfer: Jeder Stoß kostet den Geist so viele Millisekunden Lebenszeit und macht so viel
## Prozent mehr Schaden (0 = ohne).
var offering_cost_ms: float = 0.0
var offering_damage_percent: float = 0.0
## Schutzgeist: Stöße an Gegnern höchstens so weit von der Figur stoßen sie so weit von ihr weg (0 =
## ohne).
var guard_radius_px: float = 0.0
var guard_push_px: float = 0.0
## Weiterjagen: Tötet ein Stoß sein Ziel, stößt der Geist auf den nächsten Gegner im Umkreis um den
## Toten noch einmal mit so viel Prozent (0 = ohne).
var chase_radius_px: float = 0.0
var chase_damage_percent: float = 0.0
## Trauerglut: Erlischt ein Geist, machen die übrigen so lange so viel Prozent mehr Schaden, bis zu
## so vielen Stapeln mit eigener Zeit (0 = ohne).
var mourning_damage_percent: float = 0.0
var mourning_duration_ms: float = 0.0
var mourning_max_stacks: int = 0
## Geisterwacht: je lebendem Geist so viel Prozent weniger Schaden an der Figur, höchstens so viel
## (0 = ohne).
var ward_percent_per_spirit: float = 0.0
var ward_max_percent: float = 0.0

## Die Form des vierten Rangs.
var form: Form = Form.NONE
## Geisterschwarm: Schaden jedes Geists in Prozent, Lebenszeit eines gerufenen Geists, höchstens so
## viele gerufene je eigenem Geist (Funkenmeer Stufe 2: mehr) und höchstens so viele Geister
## zusammen.
var swarm_damage_percent: float = 100.0
var swarm_lifetime_ms: float = 0.0
var swarm_per_spirit: int = 0
var swarm_max_total: int = 0
## Koloss: Umkreis seines Stoßes um das Ziel (Stampfen: größer, es gilt der größere) und so weit
## stößt er Getroffene von der Mitte weg (Stampfen; 0 = gar nicht).
var colossus_radius_px: float = 0.0
var colossus_push_px: float = 0.0
## Titan: Der Koloss bildet sich nach dem Erlöschen sofort neu; Stufe 2 so viel Prozent mehr
## Schaden.
var is_titan: bool = false
var titan_damage_percent: float = 0.0
## Irrlichter: Tempo der Kugeln, ihr Trefferradius und Zuschlag auf den Umkreis in Prozent.
var wisp_speed_px: float = 0.0
var wisp_radius_px: float = 0.0
var wisp_range_percent: float = 0.0
## Übermacht: je Treffer eines anderen Geists am selben Ziel in diesem Takt so viel Prozent mehr,
## höchstens so viel (0 = ohne).
var overpower_percent: float = 0.0
var overpower_max_percent: float = 0.0
## Zwielicht: Tötet eine Kugel ihr Ziel, fliegt sie weiter und trifft mit so viel Prozent (0 =
## ohne).
var twilight_damage_percent: float = 0.0
## Sammelgeister: Kugeln im Umkreis um den Ort eines Stoßes ziehen zur Figur, so lange nach dem Stoß
## (0 = ohne).
var collect_radius_px: float = 0.0
var collect_hold_ms: float = 0.0
## Feuertaufe: Der erste Stoß eines neuen Geists macht so viel Prozent (0 = ohne).
var baptism_damage_percent: float = 0.0
## Glutfährte: Gegner auf der Linie des Sturzes (Breite) nehmen so viel Prozent eines Stoßes als
## Nebentakt, höchstens so viele je Sturz (0 = ohne).
var trail_width_px: float = 0.0
var trail_damage_percent: float = 0.0
var trail_max_targets: int = 0
## Geistersprung: Nach einem Blink stoßen die Geister sofort zu.
var leaps_after_blink: bool = false
## Letztes Geleit: Unter so viel Prozent Leben heilt jeder Stoß so viel Prozent des Lebens,
## höchstens so viel je Takt (0 = ohne).
var escort_life_percent: float = 0.0
var escort_heal_percent: float = 0.0
var escort_max_heal_percent: float = 0.0
## Funkenmeer: Erlischt ein Geist, zerfällt er in so viele Funken mit je so viel Prozent eines
## Stoßes (0 = ohne).
var spark_count: int = 0
var spark_damage_percent: float = 0.0
## Lichterbrut: Jede Kugel, die trifft, lässt so lange ein Irrlicht am Ort, das je Takt eine Kugel
## mit so viel Prozent schießt, höchstens so viele zugleich (0 = ohne).
var brood_lifetime_ms: float = 0.0
var brood_damage_percent: float = 0.0
var brood_max_count: int = 0


## Faktor auf die Lebenszeit der Geister (Langlebig), 1 = unverändert.
func get_lifetime_factor() -> float:
	return 1.0 + lifetime_bonus_percent / 100.0


## Faktor auf den Umkreis der Suche (Irrlichter), 1 = unverändert.
func get_range_factor() -> float:
	return 1.0 + wisp_range_percent / 100.0 if form == Form.WISPS else 1.0


## Faktor auf jeden Stoß aus der Form (Geisterschwarm, Titan Stufe 2), 1 = unverändert. Den Schaden
## aller Geister im Koloss rechnet `get_pack_size` zusammen mit `get_colossus_factor`.
func get_form_damage_factor() -> float:
	match form:
		Form.SWARM:
			return swarm_damage_percent / 100.0
		Form.COLOSSUS:
			return 1.0 + titan_damage_percent / 100.0
	return 1.0


## So viele Geister kreisen bei `spirit_count` Geistern: als Koloss einer, sonst alle.
func get_pack_size(spirit_count: int) -> int:
	if form == Form.COLOSSUS:
		return mini(spirit_count, 1)
	return spirit_count


## Der Koloss trägt den Schaden aller `spirit_count` Geister; ohne Koloss 1.
func get_colossus_factor(spirit_count: int) -> float:
	return float(maxi(spirit_count, 1)) if form == Form.COLOSSUS else 1.0


## Höchstens so viele gerufene Geister des Schwarms bei `spirit_count` eigenen; ohne Schwarm 0.
func get_swarm_limit(spirit_count: int) -> int:
	if form != Form.SWARM:
		return 0
	return maxi(0, mini(spirit_count * swarm_per_spirit, swarm_max_total - spirit_count))


## Faktor der Geisterwacht bei `alive_count` lebenden Geistern auf den Schaden an der Figur.
func get_ward_factor(alive_count: int) -> float:
	var percent := minf(ward_percent_per_spirit * alive_count, ward_max_percent)
	return 1.0 - percent / 100.0
