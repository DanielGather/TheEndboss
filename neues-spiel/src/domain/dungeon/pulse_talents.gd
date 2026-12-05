class_name PulseTalents
extends RefCounted
## Die Sonderverhalten der Pulsschlag-Talente (PRD Talentbäume der Zauber 6, nur im Dungeon),
## aufsummiert wie die übrigen Effekte (`AbilityEffectTally.pulse_talents`) und mit den Werten an
## den Pulsschlag gegeben (`EffectiveAbilityStats.pulse_talents`). Nur während des Aufsummierens
## verändert; ohne Talent stehen alle Werte auf 0 (= aus).
##
## - Schubwelle: Der Puls stößt jeden Getroffenen von der Mitte weg (`AbilityHit.push`, mit dem Zug
##   der Rune Strudel zusammengezählt).
## - Brandung: Ein weggestoßener Gegner, der gegen einen anderen prallt, verletzt beide
##   (`AbilityHit.impact`, `EnemyImpact`).
## - Kernhitze: Der Zustand aus der inneren Hälfte ist stärker (`AbilityHit.status_power_factor`).
## - Randglut: Der Rand macht mehr Schaden (`PulseWave`).
## - Taktgefühl: Jeder n-te Puls ist größer; Dornenschlag: Schaden an der Figur löst einen Puls aus
##   (beide `PulseStartSpell`).
## - Formen des vierten Rangs (`form`): Feuerwalze (Halbkreis in Laufrichtung mit mehr Reichweite),
##   Implosion (Zug zur Mitte, danach ein Mittelschlag) und Zwillingspuls (mehrere Pulse je Wurf),
##   mit ihren Vertiefungen (Rollende Glut, Schwerpunkt, Dreiklang) und Meisterkarten (Lawine,
##   Schwarzes Loch, Vielklang); alle im `PulseStartSpell`.
## - Nachdruck verlangsamt, Glutstau stärkt nach leeren Pulsen, Zähes Feuer heilt, Standhaft senkt
##   den Schaden an der Figur, Letzter Schlag verkürzt die Abklingzeit bei wenig Leben.

## Die Form des vierten Rangs (eine Wahl; ohne Talent `NONE`).
enum Form { NONE, FIRE_ROLLER, IMPLOSION, TWIN_PULSE }

## Schubwelle: so weit stößt der Puls jeden Getroffenen weg, in Einheiten; 0 = gar nicht.
var push_px: float = 0.0
## Brandung: der Aufprall der Gestoßenen; `null` = keiner.
var surf: ImpactEffect = null
## Kernhitze: so viel Prozent stärker ist der Zustand aus der inneren Hälfte; 0 = ohne.
var inner_status_percent: float = 0.0
## Randglut: Schaden am Rand in Prozent der Mitte; 0 = der Wert der Config.
var edge_damage_percent: float = 0.0
## Taktgefühl: jeder so vielte Puls ist größer; 0 = ohne.
var beat_every: int = 0
## Taktgefühl: so viel Prozent größer ist sein Radius.
var beat_radius_percent: float = 0.0
## Dornenschlag: Schaden des Pulses in Prozent eines Wurfs; 0 = ohne.
var thorn_damage_percent: float = 0.0
## Dornenschlag: höchstens ein Puls je so vielen Millisekunden.
var thorn_cooldown_ms: float = 0.0
## Die Form des vierten Rangs.
var form: Form = Form.NONE
## Feuerwalze: Zuschlag auf die Reichweite in Prozent.
var roller_reach_percent: float = 0.0
## Rollende Glut: die Werte des Bodens hinter der Walze (`null` = ohne) und sein Radius in Prozent
## der Reichweite.
var rolling_ember: FirePuddleParams = null
var rolling_ember_radius_percent: float = 0.0
## Lawine: Faktor auf die Reichweite der Walze (1 = ohne); stößt Getroffene bis an ihr Ende.
var avalanche_reach_factor: float = 1.0
var avalanche_pushes_to_end: bool = false
## Implosion: Zug zur Mitte in Einheiten, Radius des Mittelschlags in Prozent des Pulses, sein
## Schaden in Prozent eines Wurfs und seine Verzögerung.
var implosion_pull_px: float = 0.0
var center_radius_percent: float = 0.0
var center_damage_percent: float = 0.0
var center_delay_ms: float = 0.0
## Schwerpunkt: Prozentpunkte Krit-Chance mehr für den Mittelschlag.
var center_crit_points: float = 0.0
## Schwarzes Loch: so lange hält der Mittelschlag fest (0 = gar nicht), und so viel Prozent mehr
## Schaden nehmen Festgehaltene von jedem Treffer des Pulsschlags.
var hold_ms: float = 0.0
var held_damage_bonus_percent: float = 0.0
## Zwillingspuls: so viele Pulse je Wurf (0 = ohne), ihr Abstand und ihr Schaden in Prozent.
var twin_pulse_count: int = 0
var twin_delay_ms: float = 0.0
var twin_damage_percent: float = 0.0
## Dreiklang: jeder so vielte Wurf hat einen Puls mehr (0 = ohne).
var triad_every: int = 0
## Vielklang: so viel Prozent größer (und stärker) als der vorige ist jeder weitere Puls.
var swell_radius_percent: float = 0.0
var swell_damage_percent: float = 0.0
## Nachdruck: so viel Prozent langsamer, so lange (0 = ohne).
var slow_percent: float = 0.0
var slow_ms: float = 0.0
## Glutstau: Zuschlag je Puls ohne Treffer und höchster Zuschlag, in Prozent.
var buildup_percent_per_miss: float = 0.0
var buildup_max_percent: float = 0.0
## Zähes Feuer: Heilung je getroffenem Gegner und höchstens je Puls, in Prozent des Lebens.
var heal_percent_per_enemy: float = 0.0
var heal_max_percent: float = 0.0
## Standhaft: weniger Schaden an der Figur je Gegner im Radius und höchstens, in Prozent.
var guard_percent_per_enemy: float = 0.0
var guard_max_percent: float = 0.0
## Letzter Schlag: unter so viel Prozent Leben pulst er so viel Prozent schneller (0 = ohne).
var last_strike_hp_percent: float = 0.0
var last_strike_speed_percent: float = 0.0


## Der Schaden am Rand in Prozent der Mitte: der größere aus Config und Randglut.
func get_edge_damage_percent(config_percent: float) -> float:
	return maxf(config_percent, edge_damage_percent)


## Faktor auf den Radius des Pulses Nummer `pulse_number` (ab 1 gezählt): Taktgefühl macht jeden
## n-ten größer, sonst 1.
func get_beat_radius_factor(pulse_number: int) -> float:
	if beat_every <= 0 or pulse_number % beat_every != 0:
		return 1.0
	return 1.0 + beat_radius_percent / 100.0


## Faktor auf die Zustandsstärke eines Treffers, dessen nächster Punkt `gap_px` von der Mitte
## entfernt ist (Kernhitze in der inneren Hälfte, dieselbe Grenze wie die Meisterschaft
## Brennpunkt), sonst 1.
func get_status_power_factor(gap_px: float, radius_px: float) -> float:
	if inner_status_percent <= 0.0 or gap_px > radius_px / 2.0:
		return 1.0
	return 1.0 + inner_status_percent / 100.0


func has_thorns() -> bool:
	return thorn_damage_percent > 0.0


func is_roller() -> bool:
	return form == Form.FIRE_ROLLER


func is_implosion() -> bool:
	return form == Form.IMPLOSION


## Faktor auf den Radius eines Wurfs: die Walze reicht weiter (mit Lawine noch einmal), sonst 1.
func get_reach_factor() -> float:
	if not is_roller():
		return 1.0
	return (1.0 + roller_reach_percent / 100.0) * avalanche_reach_factor


## Der Zug der Implosion an einem Gegner `gap_px` von der Mitte: höchstens bis zur Mitte; ohne 0.
func get_implosion_pull(gap_px: float) -> float:
	if not is_implosion():
		return 0.0
	return clampf(gap_px, 0.0, implosion_pull_px)


## So viele Pulse hat der Wurf Nummer `cast_number` (ab 1 gezählt): ohne Zwillingspuls einen, mit
## Dreiklang jeder n-te einen mehr.
func get_pulse_count(cast_number: int) -> int:
	if form != Form.TWIN_PULSE or twin_pulse_count <= 1:
		return 1
	if triad_every > 0 and cast_number % triad_every == 0:
		return twin_pulse_count + 1
	return twin_pulse_count


## Faktor auf den Schaden des Pulses Nummer `index` eines Wurfs (0 = der erste): der Anteil des
## Zwillingspulses, mit Vielklang je Puls mehr.
func get_pulse_damage_factor(index: int) -> float:
	if form != Form.TWIN_PULSE or twin_pulse_count <= 1:
		return 1.0
	return twin_damage_percent / 100.0 * pow(1.0 + swell_damage_percent / 100.0, index)


## Faktor auf den Radius des Pulses Nummer `index` eines Wurfs (Vielklang), sonst 1.
func get_pulse_radius_factor(index: int) -> float:
	return pow(1.0 + swell_radius_percent / 100.0, index)


## Glutstau: Faktor auf den Schaden nach so vielen Pulsen ohne Treffer, höchstens der größte.
func get_buildup_factor(missed_pulses: int) -> float:
	return 1.0 + minf(missed_pulses * buildup_percent_per_miss, buildup_max_percent) / 100.0


## Zähes Feuer: Heilung in Prozent des Lebens für einen Puls, der so viele Gegner trifft.
func get_heal_percent(enemy_count: int) -> float:
	return minf(enemy_count * heal_percent_per_enemy, heal_max_percent)


## Standhaft: Faktor auf den Schaden an der Figur mit so vielen Gegnern im Radius.
func get_damage_taken_factor(enemy_count: int) -> float:
	return 1.0 - minf(enemy_count * guard_percent_per_enemy, guard_max_percent) / 100.0


## Letzter Schlag: Faktor auf die Abklingzeit bei diesem Anteil am Leben (unter der Schwelle
## geteilt durch 1 + Tempo), sonst 1.
func get_cooldown_factor(hp_fraction: float) -> float:
	if last_strike_speed_percent <= 0.0 or hp_fraction >= last_strike_hp_percent / 100.0:
		return 1.0
	return 1.0 / (1.0 + last_strike_speed_percent / 100.0)
