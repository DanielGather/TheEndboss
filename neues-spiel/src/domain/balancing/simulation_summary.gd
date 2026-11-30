class_name SimulationSummary
extends RefCounted
## Die Auswertung vieler simulierter Kämpfe oder Dungeon-Läufe einer Zelle (PRD
## Balancing-Simulation 2.3, Schritt 4, und 2.4): Erfolgsquote, Dauer (Median, Mittelwert,
## Streubreite als 10. bis 90. Perzentil), Median des Restlebens bei Sieg (wie knapp die Siege
## waren) und für die Kalibrierung die mittleren Treffer und Ausweichen je Mechanik und die
## mittleren Fehlschüsse. Nach `from_results` nie verändert.

## Wie viele Kämpfe ausgewertet wurden.
var run_count: int
## Anteil der Siege (0 bis 1).
var success_rate: float
## Anteil der Kämpfe, die am Zeitlimit endeten (0 bis 1).
var timeout_rate: float
## Median der Kampfdauer in Sekunden (aller Kämpfe, Sieg wie Niederlage).
var median_fight_time_s: float
## Mittelwert der Kampfdauer in Sekunden.
var mean_fight_time_s: float
## 10. Perzentil der Kampfdauer in Sekunden (die kurzen Kämpfe).
var fight_time_p10_s: float
## 90. Perzentil der Kampfdauer in Sekunden (die langen Kämpfe).
var fight_time_p90_s: float
## Median des Restlebens bei Sieg als Anteil (0 bis 1); 0 ohne Sieg.
var median_remaining_hp_at_victory: float
## Median der erreichten Zeit bei Niederlage in Sekunden (im Dungeon: wie lange die Figur
## durchhält); 0 ohne Niederlage.
var median_time_at_defeat_s: float
## Mittlere Treffer je Kampf und Mechanik.
var mean_hits_taken: Dictionary[CombatMechanic.Kind, float] = {}
## Mittleres Ausweichen je Kampf und Mechanik.
var mean_dodges: Dictionary[CombatMechanic.Kind, float] = {}
## Mittlere Fehlschüsse je Kampf.
var mean_misses: float
## Schaden pro Sekunde über alle Durchläufe: aller Schaden durch alle Zeit.
var damage_per_second: float


## Die Auswertung dieser Kämpfe; ohne Kämpfe alles 0.
static func from_results(results: Array[SimulationRunResult]) -> SimulationSummary:
	var summary := SimulationSummary.new()
	summary.run_count = results.size()
	if results.is_empty():
		return summary
	var times: Array[float] = []
	var victory_hp: Array[float] = []
	var defeat_times: Array[float] = []
	var victories := 0
	var timeouts := 0
	var misses := 0
	var damage := 0.0
	for result in results:
		damage += result.damage_dealt
		times.append(result.fight_time_s)
		misses += result.misses
		if result.is_victory:
			victories += 1
			victory_hp.append(result.remaining_hp_fraction)
		else:
			defeat_times.append(result.fight_time_s)
		if result.is_timed_out:
			timeouts += 1
		_add_counts(summary.mean_hits_taken, result.hits_taken)
		_add_counts(summary.mean_dodges, result.dodges)
	var count := float(results.size())
	summary.success_rate = victories / count
	summary.timeout_rate = timeouts / count
	summary.median_fight_time_s = median(times)
	summary.mean_fight_time_s = _sum(times) / count
	summary.fight_time_p10_s = percentile(times, 0.1)
	summary.fight_time_p90_s = percentile(times, 0.9)
	summary.median_remaining_hp_at_victory = median(victory_hp)
	summary.median_time_at_defeat_s = median(defeat_times)
	summary.mean_misses = misses / count
	var total_time := _sum(times)
	summary.damage_per_second = damage / total_time if total_time > 0.0 else 0.0
	_divide(summary.mean_hits_taken, count)
	_divide(summary.mean_dodges, count)
	return summary


## Der Median (bei gerader Anzahl der Mittelwert der beiden mittleren); 0 für keine Werte.
static func median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var middle := floori(sorted.size() / 2.0)
	if sorted.size() % 2 == 1:
		return sorted[middle]
	return (sorted[middle - 1] + sorted[middle]) / 2.0


## Das Perzentil `share` (0 bis 1) nach dem nächsten Rang; 0 für keine Werte.
static func percentile(values: Array[float], share: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var rank := clampi(ceili(share * sorted.size()) - 1, 0, sorted.size() - 1)
	return sorted[rank]


static func _sum(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total


static func _add_counts(
	totals: Dictionary[CombatMechanic.Kind, float], counts: Dictionary[CombatMechanic.Kind, int]
) -> void:
	for kind in counts:
		totals[kind] = totals.get(kind, 0.0) + counts[kind]


static func _divide(totals: Dictionary[CombatMechanic.Kind, float], count: float) -> void:
	for kind in totals:
		totals[kind] = totals[kind] / count
