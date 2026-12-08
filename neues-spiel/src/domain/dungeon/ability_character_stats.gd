class_name AbilityCharacterStats
extends RefCounted
## Die Charakterwerte, die eine Fähigkeit des Dungeons braucht (`AbilityCharacterStats` in
## computeEffectiveAbilityStats.ts in TheIdle): Angriffsschaden, Krit-Chance, Krit-Schaden,
## Abklingzeit-Verringerung und Lebensraub (Regel 9: Alle Zahlen kommen aus den Endwerten, nie aus
## einer Fähigkeits-Config). Dazu der Basiswert des Angriffsschadens (`STAT_RANGES.attackDamage.
## default` der Referenz, importiert die Funktion dort selbst; hier ein Parameter, Regel 5): Er ist
## die Bezugsgröße der Schadensskalierung. Nach `create` wird das Objekt nie verändert; ändern sich
## die Endwerte (`GameState.stats_changed`), entsteht ein neues.

## Grundwert des Angriffsschadens (`FinalStats.get_attack_base`): der Stab, ohne die Prozente von
## Ausrüstung und Passivbaum (PRD Schadensrechnung wie in PoE, Daniel 07.12.).
var attack_damage: float
## Chance auf einen kritischen Treffer, 0 bis 1 (`crit_chance`).
var crit_chance: float
## Faktor eines kritischen Treffers, 2 = 200 % (`crit_damage`).
var crit_damage: float
## Abklingzeit-Verringerung, 0 bis 1 (`cooldown_reduction`).
var cooldown_reduction: float
## Lebensraub, 0 bis 1 (`lifesteal`).
var lifesteal: float
## Der Basiswert des Angriffsschadens (`CharacterConfig.attack_damage.default_value`), größer als 0.
var attack_damage_baseline: float
## Maximales Leben (`max_hp`); für die Anzeige und die Rune Blutmagie (Leben als Schaden).
var max_hp: float = 0.0
## Regeneration in Leben pro Sekunde (`hp_regen`, im Lauf mit dem Zuschlag der Upgrades).
var hp_regen: float = 0.0
## Bewegungsgeschwindigkeit (`move_speed`, im Lauf mit dem Zuschlag der Upgrades).
var move_speed: float = 0.0
## Grundwert des Bewegungstempos (`CharacterConfig.move_speed.default_value`): Bezugsgröße der
## Rune Sturmschritt. 0 = nicht gesetzt.
var move_speed_baseline: float = 0.0
## Wirkungsbereich, 0,2 = +20 % Radius (`area_of_effect`): Flächen, Auren und Explosionen der
## Geschosse (PRD Elemente und Zustände 8.1).
var area_of_effect: float = 0.0
## Zustandsstärke, 0,5 = +50 % (`status_power`): Brand, Kälte und Schock (PRD Elemente und
## Zustände 8.2).
var status_power: float = 0.0
## Prozente auf den Angriffsschaden aus Ausrüstung, Rahmen und Passivbaum in Prozent (12 = +12 %,
## `FinalStats.get_attack_increased`). Sie liegen im selben Topf wie die Zuschläge der Runen,
## Karten und Talente (PRD Schadensrechnung wie in PoE, Daniel 07.12.).
var attack_increased_percent: float = 0.0
## Die Prozent-Knoten auf den Angriffsschaden (Berufung, Schlüsselknoten) in Prozent (6 = ×1,06,
## `StatBreakdown.percent_bonus`). Sie stecken schon in `attack_damage` als eigener Faktor; die
## Anzeige nennt sie getrennt vom Stab (Daniel 08.12.).
var attack_more_percent: float = 0.0


static func create(
	attack_damage_value: float,
	crit_chance_value: float,
	crit_damage_factor: float,
	reduction: float,
	lifesteal_value: float,
	baseline: float
) -> AbilityCharacterStats:
	assert(baseline > 0.0, "Der Basiswert des Angriffsschadens ist positiv: %f" % baseline)
	var stats := AbilityCharacterStats.new()
	stats.attack_damage = attack_damage_value
	stats.crit_chance = crit_chance_value
	stats.crit_damage = crit_damage_factor
	stats.cooldown_reduction = reduction
	stats.lifesteal = lifesteal_value
	stats.attack_damage_baseline = baseline
	return stats


## Dieselben Werte mit den Krit-Zuschlägen der Upgrades im Lauf (Prozentpunkte auf Krit-Chance und
## Krit-Schaden). Die Krit-Chance bleibt bei höchstens 100 %. Das Original bleibt unverändert.
func with_run_bonuses(bonuses: AbilityEffectTally) -> AbilityCharacterStats:
	var boosted := AbilityCharacterStats.create(
		attack_damage,
		minf(1.0, crit_chance + bonuses.crit_chance_bonus_percent / 100.0),
		crit_damage + bonuses.crit_damage_bonus_percent / 100.0,
		cooldown_reduction,
		lifesteal,
		attack_damage_baseline
	)
	boosted.max_hp = max_hp
	boosted.hp_regen = hp_regen + bonuses.hp_regen_bonus
	boosted.move_speed = move_speed * (1.0 + bonuses.move_speed_bonus_percent / 100.0)
	boosted.move_speed_baseline = move_speed_baseline
	boosted.area_of_effect = area_of_effect
	boosted.status_power = status_power
	boosted.attack_increased_percent = attack_increased_percent
	boosted.attack_more_percent = attack_more_percent
	return boosted


## Die Werte aus den Endwerten des Charakters (jeweils der begrenzte `total`); der Basiswert des
## Angriffsschadens kommt aus der `CharacterConfig`.
static func from_final_stats(
	final_stats: FinalStats, character_config: CharacterConfig
) -> AbilityCharacterStats:
	var stats := create(
		final_stats.get_attack_base(),
		final_stats.crit_chance.total,
		final_stats.crit_damage.total,
		final_stats.cooldown_reduction.total,
		final_stats.lifesteal.total,
		character_config.attack_damage.default_value
	)
	stats.max_hp = final_stats.max_hp.total
	stats.hp_regen = final_stats.hp_regen.total
	stats.move_speed = final_stats.move_speed.total
	stats.move_speed_baseline = character_config.move_speed.default_value
	stats.area_of_effect = final_stats.area_of_effect.total
	stats.status_power = final_stats.status_power.total
	stats.attack_increased_percent = final_stats.get_attack_increased() * 100.0
	stats.attack_more_percent = final_stats.attack_damage.percent_bonus * 100.0
	return stats


## Der Angriffsschaden mit den Prozenten von Ausrüstung und Passivbaum (für die Anzeige; ein Treffer
## legt die Prozente in den Topf seiner Zuschläge).
func get_total_attack_damage() -> float:
	return attack_damage * (1.0 + attack_increased_percent / 100.0)


## Wie viel mal der Basiswert der Charakter an Angriffsschaden hat: Mit diesem Faktor wird der
## Grundschaden jeder Fähigkeit multipliziert (PRD 5.2: "nicht direkt attackDamage als Ersatz,
## sondern als Multiplikator").
func get_damage_scale() -> float:
	return attack_damage / attack_damage_baseline


## Faktor auf einen Radius: 1 plus die Radius-Zuschläge der Effekte (`bonus_percent` in Prozent,
## z. B. `AbilityEffectTally.area_bonus_percent`) plus der Wirkungsbereich. Beide addieren sich.
func get_area_factor(bonus_percent: float = 0.0) -> float:
	return 1.0 + bonus_percent / 100.0 + area_of_effect
