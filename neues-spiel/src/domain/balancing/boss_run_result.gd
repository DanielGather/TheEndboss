class_name BossRunResult
extends RefCounted
## Das Ergebnis eines simulierten Boss-Kampfs (PRD Balancing-Simulation 2.3, Schritt 3): Sieg oder
## Niederlage, Kampfdauer, Restleben bei Sieg, und was dabei geschah. Nach `create` nie verändert.

## Hat die Figur den Boss besiegt?
var is_victory: bool
## Endete der Kampf am Zeitlimit (zählt als Niederlage)?
var is_timed_out: bool
## Kampfzeit bis zur Entscheidung in Sekunden.
var fight_time_s: float
## Leben der Figur am Ende als Anteil (0 bis 1).
var remaining_hp_fraction: float
## Getroffen je Mechanik.
var hits_taken: Dictionary[CombatMechanic.Kind, int] = {}
## Ausgewichen je Mechanik.
var dodges: Dictionary[CombatMechanic.Kind, int] = {}
## Feuerbälle, die die Arena ohne Treffer verlassen haben.
var misses: int


static func create(
	victory: bool,
	timed_out: bool,
	time_s: float,
	hp_fraction: float,
	hits: Dictionary[CombatMechanic.Kind, int],
	dodged: Dictionary[CombatMechanic.Kind, int],
	miss_count: int
) -> BossRunResult:
	var result := BossRunResult.new()
	result.is_victory = victory
	result.is_timed_out = timed_out
	result.fight_time_s = time_s
	result.remaining_hp_fraction = hp_fraction
	result.hits_taken = hits
	result.dodges = dodged
	result.misses = miss_count
	return result
