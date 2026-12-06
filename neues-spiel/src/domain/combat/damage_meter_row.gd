class_name DamageMeterRow
extends RefCounted
## Eine Zeile oder Unterzeile des Damage-Meters zum Zeitpunkt der Abfrage (PRD Damage-Meter A3,
## `DamageMeterTally.get_rows`/`get_parts`): was eine Quelle bisher angerichtet hat. Effektiver
## Schaden (E4: abgezogenes Leben plus geschluckter Gegner-Schild) und Overkill getrennt; DPS
## seit Erhalt (E2) mit der aktiven Zeit ihrer Zeile, mindestens der Anlaufzeit. Ein
## Schnappschuss: Spätere Treffer ändern ihn nicht.

## Die Zeile (`DamageMeterSource.OWNER_*`).
var owner_id: StringName
## Der Teil (`DamageMeterSource.PART_*`); leer für die ganze Zeile.
var part_id: StringName = &""
## Effektiver Schaden.
var total_effective: float = 0.0
## Schaden über das Restleben hinaus.
var overkill: float = 0.0
## Treffer (ohne Takte).
var hit_count: int = 0
## Takte (Brand, Pfützen, Boden).
var tick_count: int = 0
## Kritische Treffer (Takte zählen nie als Krit).
var crit_count: int = 0
## Der höchste effektive Schaden eines Treffers oder Takts.
var highest_hit: float = 0.0
## Der höchste effektive Schaden eines kritischen Treffers; 0 ohne Krit.
var highest_crit: float = 0.0
## Tödliche Treffer und Takte.
var kill_count: int = 0
## Wie lange die Zeile im Lauf verfügbar war (ms).
var active_ms: float = 0.0
## Schaden je Sekunde seit Erhalt (aktive Zeit, mindestens die Anlaufzeit).
var dps_since_gain: float = 0.0
## Schaden je Sekunde über den ganzen Lauf (mindestens die Anlaufzeit).
var dps_over_run: float = 0.0


## Anteil der kritischen Treffer an den Treffern (0 bis 1); 0 ohne Treffer.
func get_crit_rate() -> float:
	return float(crit_count) / hit_count if hit_count > 0 else 0.0


## Durchschnittlicher effektiver Schaden je Treffer oder Takt; 0 ohne beides.
func get_average() -> float:
	var count := hit_count + tick_count
	return total_effective / count if count > 0 else 0.0


## Ist es eine Unterzeile (ein Teil)?
func is_part() -> bool:
	return not part_id.is_empty()
