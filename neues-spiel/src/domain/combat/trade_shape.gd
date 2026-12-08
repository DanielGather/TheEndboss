class_name TradeShape
extends RefCounted
## Was die Tausch-Runen am Start-Zauber ändern (PRD Kettenblitz/Pulsschlag 6, Etappe 9): Blutmagie
## und Lebensquell lassen maximales Leben und Regeneration als Angriffsschaden zählen, Sturmschritt
## macht Bewegungstempo zu Schaden, Kalte Präzision nimmt die Krits, Alles auf Krit setzt alles auf
## sie. Gleich im Dungeon (`EffectiveAbilityStats`, gerechnet in `AbilityStats.compute`) und im
## Boss-Kampf (`BossFireballBoost`, angewendet in `PlayerSpellcaster`). Ohne Rune ändert es
## nichts. Nur während des Aufsummierens (`AbilityEffectTally`) verändert.
##
## Die Anteile aus Leben und Regeneration kommen zum Angriffsschaden dazu, bevor der Zauber daraus
## seinen Schaden rechnet: So nimmt jeder Treffer sie mit seinem eigenen Schadensfaktor mit (PRD
## 4.3: Sprung, Rand des Pulses, zusätzliches Geschoss), und Takte (Brand, liegender Boden) bekommen
## nur ihren Anteil am Treffer, nie einen festen Betrag je Takt. „Ohne Krit −30 %“ steckt als Faktor
## im Schaden und als Ausgleich im Krit-Schaden: Ein Treffer ohne Krit macht 70 %, ein Krit den
## Krit-Schaden mit Zuschlag auf den vollen Schaden. So gilt es an jeder Stelle, die würfelt.

## Welche Regel für Krits gilt: Es wirkt die vordere der zwei Krit-Runen (PRD 6).
## FOCUS: Schlüsselstein Kritischer Fokus (PRD Karten 10.3), keine Krits, Krit-Chance wird Schaden.
enum CritRule { NORMAL, NO_CRIT, CRIT_ONLY, FOCUS }

## Blutmagie: so viel Prozent des maximalen Lebens zählen als Angriffsschaden; 0 = ohne.
var life_damage_percent: float = 0.0
## Blutmagie: um so viel Prozent sinkt der Anteil aus dem Angriffsschaden selbst.
var attack_price_percent: float = 0.0
## Lebensquell: so viel Prozent der Regeneration je Sekunde zählen als Angriffsschaden; 0 = ohne.
var regen_damage_percent: float = 0.0
## Lebensquell: Faktor auf die Heilung der Regeneration (1 = voll, 0,5 = halb).
var regen_heal_factor: float = 1.0
## Sturmschritt: Zuschlag auf den Schaden in Prozent je `speed_step` Bewegungstempo über dem
## Grundwert; 0 = ohne.
var speed_damage_percent: float = 0.0
## Sturmschritt: so viel Bewegungstempo ist ein Schritt des Zuschlags.
var speed_step: float = 10.0
## Sturmschritt: Abzug vom Schaden eines Wurfs im Stillstand in Prozent.
var standstill_price_percent: float = 0.0
## Die Regel für Krits (Kalte Präzision, Alles auf Krit).
var crit_rule: CritRule = CritRule.NORMAL
## Alles auf Krit: Zuschlag auf den Krit-Schaden in Prozentpunkten.
var crit_damage_bonus_percent: float = 0.0
## Alles auf Krit: Abzug von Treffern ohne Krit in Prozent.
var non_crit_price_percent: float = 0.0
## Kritischer Fokus: Punkte mehr Schaden je Punkt Krit-Chance (0 = ohne).
var crit_focus_factor: float = 0.0


## Der Angriffsschaden, aus dem der Zauber rechnet: der eigene (Blutmagie: weniger) plus die Anteile
## aus maximalem Leben und Regeneration.
func get_attack_damage(attack_damage: float, max_hp: float, hp_regen: float) -> float:
	return (
		attack_damage * (1.0 - attack_price_percent / 100.0)
		+ max_hp * life_damage_percent / 100.0
		+ hp_regen * regen_damage_percent / 100.0
	)


## Faktor auf jeden Treffer: Sturmschritt (Tempo über dem Grundwert, nie unter 1) mal dem Abzug
## ohne Krit (Alles auf Krit).
func get_damage_factor(move_speed: float, move_speed_baseline: float) -> float:
	return get_speed_factor(move_speed, move_speed_baseline) * get_non_crit_factor()


## Sturmschritt: 1 plus der Zuschlag je Schritt Bewegungstempo über dem Grundwert (anteilig).
func get_speed_factor(move_speed: float, move_speed_baseline: float) -> float:
	if speed_damage_percent <= 0.0 or speed_step <= 0.0:
		return 1.0
	var steps := maxf(0.0, move_speed - move_speed_baseline) / speed_step
	return 1.0 + steps * speed_damage_percent / 100.0


## Sturmschritt: Faktor auf einen Wurf im Stillstand (sonst 1).
func get_standstill_factor(is_standing: bool) -> float:
	if not is_standing:
		return 1.0
	return 1.0 - standstill_price_percent / 100.0


## Alles auf Krit: der Anteil, den ein Treffer ohne Krit macht (sonst 1).
func get_non_crit_factor() -> float:
	if crit_rule != CritRule.CRIT_ONLY:
		return 1.0
	return 1.0 - non_crit_price_percent / 100.0


## Kann der Zauber kritisch treffen (auch nach einem Blink)? Nicht mit Kalter Präzision und nicht
## mit Kritischem Fokus.
func allows_crit() -> bool:
	return crit_rule != CritRule.NO_CRIT and crit_rule != CritRule.FOCUS


## Kritischer Fokus: Faktor auf jeden Treffer aus der Krit-Chance vor der Regel (0 bis 1), außerhalb
## der Grenze des Mehr-Topfs (Daniel, 08.12.2026); ohne 1.
func get_crit_focus_factor(raw_crit_chance: float) -> float:
	if crit_rule != CritRule.FOCUS:
		return 1.0
	return 1.0 + crit_focus_factor * clampf(raw_crit_chance, 0.0, 1.0)


func get_crit_chance(crit_chance: float) -> float:
	return crit_chance if allows_crit() else 0.0


## Die Krit-Chance der Zusatz-Fähigkeiten (Welle, Mantel, Schauer, Feuersturm): Sie kennen nur
## Kritischen Fokus (dann 0), die übrigen Krit-Regeln gelten dem Start-Zauber.
func get_focused_crit_chance(crit_chance: float) -> float:
	return 0.0 if crit_rule == CritRule.FOCUS else crit_chance


## Der Krit-Schaden relativ zum Schaden mit Abzug (Alles auf Krit: mit Zuschlag, geteilt durch den
## Anteil ohne Krit, damit ein Krit den vollen Schaden mal Krit-Schaden mit Zuschlag macht).
func get_crit_damage(crit_damage: float) -> float:
	if crit_rule != CritRule.CRIT_ONLY:
		return crit_damage
	return (crit_damage + crit_damage_bonus_percent / 100.0) / get_non_crit_factor()


## Die Werte eines Zaubers im Boss-Kampf mit den Tausch-Runen (Regel 9: alles aus den Endwerten).
func apply_to_combat_stats(
	stats: SpellCombatStats,
	max_hp: float,
	hp_regen: float,
	move_speed: float,
	move_speed_baseline: float
) -> SpellCombatStats:
	var attack_damage := get_attack_damage(stats.damage, max_hp, hp_regen)
	return SpellCombatStats.create(
		attack_damage * get_damage_factor(move_speed, move_speed_baseline),
		get_crit_chance(stats.crit_chance),
		get_crit_damage(stats.crit_damage),
		stats.cooldown_reduction
	)


## Die Werte eines Wurfs im Boss-Kampf: im Stillstand mit dem Abzug von Sturmschritt.
func apply_standstill(stats: SpellCombatStats, is_standing: bool) -> SpellCombatStats:
	var factor := get_standstill_factor(is_standing)
	if factor == 1.0:
		return stats
	return SpellCombatStats.create(
		stats.damage * factor, stats.crit_chance, stats.crit_damage, stats.cooldown_reduction
	)
