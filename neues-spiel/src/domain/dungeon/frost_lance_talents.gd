class_name FrostLanceTalents
extends RefCounted
## Die Sonderverhalten der Frostlanzen-Talente (PRD Talentbäume der Zauber 7.1, nur im Dungeon),
## aufsummiert wie die übrigen Effekte (`AbilityEffectTally.lance_talents`) und mit den Werten an
## die Frostlanze gegeben (`EffectiveAbilityStats.lance_talents`). Nur während des Aufsummierens
## verändert; ohne Talent stehen alle Werte auf 0 (= aus).
##
## Die Geschosse tragen sie als `FrostLanceMark` (`FrostLanceShots`), die Treffer werten
## `FrostLanceHitRules` aus. Frost-Talente (Kälte, Einfrieren, Zersplittern) wirken nur, solange
## die Lanze Frost ist (`FrostLanceMark.is_frost`); mit Blitzwechsel tun sie nichts.
##
## - Klirrkälte: Die Lanze füllt mehr Kälte.
## - Reifbahn: Gegner knapp neben der Bahn bekommen Kälte ohne Schaden.
## - Glaseis: Von der Lanze Eingefrorene zersplittern auch am nächsten Treffer anderer Quellen.
## - Eisnagel: Das erste Ziel jeder Lanze steht kurz still.
## - Schockfrost: Friert die Lanze einen ein, frieren stark Unterkühlte im Umkreis mit ein.
## - Splitterkette: Scherben zersplittern weitere Eingefrorene.
## - Nachsetzen: Stirbt das erste Ziel schnell, ist die Abklingzeit kürzer
##   (`FrostLanceFollowUp`).
## - Formen des vierten Rangs (`form`): Eisspeer-Fächer (mehrere dünne Lanzen ohne Durchschlag
##   nacheinander auf dasselbe Ziel, `FrostLanceForms.fan_plans`), Gletscher (Eiswand am Ende der
##   Bahn, `FrostLanceGround`) und Frostkern (kein Durchschlag, Kälte ohne Schaden im Umkreis), mit
##   Vertiefungen (Sternfächer, Bruchkante, Kernsplitter) und Meisterkarten (Polarwind, Eiskerker,
##   Frostkaskade).
## - Ewiges Eis, Dampfstoß, Frostsaat (`FrostLanceHitRules`, `FrostLanceGround`), Eisgeburt
##   (`FrostLanceGround`), Notfrost (`FrostLanceStartSpell.adapt`).

## Die Form des vierten Rangs (eine Wahl; ohne Talent `NONE`).
enum Form { NONE, FAN, GLACIER, FROST_CORE }

## Klirrkälte: Zuschlag auf die Kälte der Lanze in Prozent, additiv.
var chill_bonus_percent: float = 0.0
## Reifbahn: so weit neben der Bahn (Rand zu Rand) bekommen Gegner Kälte; 0 = ohne Reifbahn.
var frost_path_px: float = 0.0
## Reifbahn: Anteil der Kälte eines Lanzentreffers in Prozent.
var frost_path_percent: float = 0.0
## Glaseis: Anteil des fremden Treffers, der als Scherben geht, in Prozent; 0 = ohne Glaseis.
var glass_ice_percent: float = 0.0
## Eisnagel: so lange steht das erste Ziel still (ms), Elite so lange, Sperre je Gegner (ms);
## 0 = ohne Eisnagel.
var nail_ms: float = 0.0
var nail_elite_ms: float = 0.0
var nail_lockout_ms: float = 0.0
## Schockfrost: Umkreis um den Eingefrorenen (0 = ohne) und Mindest-Kälte der Mitgefrorenen in
## Prozent der vollen Kälte.
var flash_freeze_radius_px: float = 0.0
var flash_freeze_min_chill_percent: float = 0.0
## Splitterkette: so viele weitere Eingefrorene zersplittern höchstens je Lanze; 0 = ohne.
var shatter_chain_max: int = 0
## Nachsetzen: Stirbt das erste Ziel innerhalb dieser Zeit (ms), wird die laufende Abklingzeit um
## diesen Anteil (Prozent) kürzer; 0 = ohne Nachsetzen.
var follow_up_window_ms: float = 0.0
var follow_up_cooldown_percent: float = 0.0
## Die Form des vierten Rangs.
var form: Form = Form.NONE
## Eisspeer-Fächer: Lanzen je Geschoss (Sternfächer: mehr, es gilt die größere Zahl), Schaden je
## Lanze in Prozent (Polarwind Stufe 2: mehr), Abstand der Lanzen (ms), höchstens Lanzen je Wurf.
var fan_count: int = 0
var fan_damage_percent: float = 0.0
var fan_delay_ms: float = 0.0
var fan_max_lances: int = 0
## Polarwind: so schnell lenken die übrigen Lanzen eines Fächers zum nächsten Gegner, wenn ihr Ziel
## zersplittert (Grad je Sekunde); 0 = ohne.
var polar_turn_deg_per_s: float = 0.0
## Gletscher: wie lange die Eiswand steht (ms), Länge und Breite (Einheiten), Takt (ms), Anteil des
## Treffers je Takt (Prozent; Eiskerker Stufe 2: mehr), höchstens so viele Wände.
var wall_duration_ms: float = 0.0
var wall_length_px: float = 0.0
var wall_width_px: float = 0.0
var wall_tick_ms: float = 0.0
var wall_tick_percent: float = 0.0
var wall_max_count: int = 0
## Eiskerker: statt einer Wand ein Eisring mit diesem Umkreis; 0 = Wand.
var ring_radius_px: float = 0.0
## Bruchkante: Beim Schmelzen zersplittern die Festgehaltenen.
var breaks_on_melt: bool = false
## Frostkern: Umkreis der Kälte (0 = ohne); Kernsplitter: höchstens so viele Zersplitterte je Wurf.
var core_radius_px: float = 0.0
var core_shatter_max: int = 0
## Frostkaskade: Umkreis des kleinen Frostkerns (0 = ohne) und höchstens so viele je Wurf.
var cascade_radius_px: float = 0.0
var cascade_max: int = 0
## Ewiges Eis: Schutz nach dem Auftauen (ms) für Kälte der Lanze; 0 = wie in der Config.
var immunity_ms: float = 0.0
## Dampfstoß: Zuschlag auf den restlichen Brandschaden in Prozent; 0 = ohne.
var steam_bonus_percent: float = 0.0
## Frostsaat: wie lange ein Kristall liegt (ms; 0 = ohne), sein Umkreis, höchstens so viele.
var seed_duration_ms: float = 0.0
var seed_radius_px: float = 0.0
var seed_max_count: int = 0
## Eisgeburt: Schaden der Lanze in Prozent (0 = ohne), höchstens so viele je Sekunde.
var birth_damage_percent: float = 0.0
var birth_max_per_s: int = 0
## Notfrost: unter diesem Anteil am Leben (Prozent) friert jede Lanze ihr erstes Ziel ein; 0 = ohne.
var last_frost_hp_percent: float = 0.0


## Schlägt die Lanze durch? Fächer und Frostkern nicht (auch nicht mit Runen).
func has_pierce() -> bool:
	return form != Form.FAN and form != Form.FROST_CORE


## Der Faktor auf die Kälte der Lanze (Klirrkälte) zu dem der Config.
func get_chill_factor(config_factor: float) -> float:
	return config_factor * (1.0 + chill_bonus_percent / 100.0)
