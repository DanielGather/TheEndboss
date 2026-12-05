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


## Der Faktor auf die Kälte der Lanze (Klirrkälte) zu dem der Config.
func get_chill_factor(config_factor: float) -> float:
	return config_factor * (1.0 + chill_bonus_percent / 100.0)
