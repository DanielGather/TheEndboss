class_name AreaShape
extends RefCounted
## Was die Flächen-Runen am Pulsschlag ändern (PRD Kettenblitz/Pulsschlag 6, Etappe 8), außer
## Schaden, Radius und Abklingzeit (die tragen die gemeinsamen Summen): ob die Fläche als brennender
## Boden liegen bleibt (Verweilen) und wie weit ein Puls getroffene Gegner zur Mitte zieht
## (Strudel). Gleich im Dungeon (`EffectiveAbilityStats`) und im Boss-Kampf (`BossFireballBoost`).
## Ohne Rune ändert es nichts. Nur während des Aufsummierens (`AbilityEffectTally`) verändert.

## Die Werte des liegenden Bodens (Verweilen); `null` = die Fläche bleibt nicht liegen.
var ground: FirePuddleParams = null
## So weit zieht ein Puls jeden getroffenen Gegner zur Mitte, in Einheiten (Strudel); 0 = gar nicht.
var pull_px: float = 0.0


## Wie weit ein Ziel, dessen nächster Punkt `gap_px` von der Mitte entfernt ist, zur Mitte gezogen
## wird: höchstens `pull_px`, nie über die Mitte hinaus.
func get_pull_distance(gap_px: float) -> float:
	return clampf(gap_px, 0.0, pull_px)
