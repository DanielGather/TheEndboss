class_name SpellCombatStats
extends RefCounted
## Die Charakterwerte, die ein Zauber der Spielfigur braucht (`FireballCombatStats` in
## fireball.behavior.ts in TheIdle; seit PRD Kettenblitz/Pulsschlag 4.2 für jeden Start-Zauber):
## Grundschaden, Krit-Chance, Krit-Schaden und Abklingzeit-Verringerung (Regel 9). Die
## Zahlen kommen aus den Endwerten (`from_final_stats`, `readPlayerCombatSnapshot` in BossGame.ts),
## nie aus der `FireballConfig`. Nach `create` wird das Objekt nie verändert; ändern sich die
## Endwerte (`GameState.stats_changed`), entsteht ein neues.

## Grundschaden pro Treffer (`attack_damage`).
var damage: float
## Chance auf einen kritischen Treffer, 0 bis 1 (`crit_chance`).
var crit_chance: float
## Faktor, mit dem ein kritischer Treffer den Schaden vervielfacht, 2 = 200 % (`crit_damage`).
var crit_damage: float
## Abklingzeit-Verringerung, 0 bis 1 (`cooldown_reduction`).
var cooldown_reduction: float
## Faktor auf die Flächen dieses Wurfs (Explosion, Pulsschlag; Schlüsselknoten Ruhepol), 1 =
## unverändert. Nur der Wurf selbst liest ihn; abgeleitete Werte beginnen wieder bei 1.
var area_scale: float = 1.0
## So viel-mal so viele Geschosse hat dieser Wurf (Runenwort Sperrfeuer), 1 = unverändert. Nur der
## Wurf selbst liest ihn.
var projectile_factor: int = 1
## Prozente auf den Angriffsschaden aus Ausrüstung, Rahmen und Passivbaum (12 = +12 %); sie stecken
## schon in `damage`. `BossFireballBoost.apply_to_stats` legt sie mit den Zuschlägen der Runen in
## einen Topf (PRD Schadensrechnung wie in PoE, Daniel 07.12.).
var attack_increased_percent: float = 0.0


static func create(
	attack_damage: float, crit_chance_value: float, crit_damage_factor: float, reduction: float
) -> SpellCombatStats:
	var stats := SpellCombatStats.new()
	stats.damage = attack_damage
	stats.crit_chance = crit_chance_value
	stats.crit_damage = crit_damage_factor
	stats.cooldown_reduction = reduction
	return stats


## Dieselben Werte mit `factor` als Faktor auf die Flächen. Das Original bleibt unverändert.
func with_area_scale(factor: float) -> SpellCombatStats:
	var adapted := create(damage, crit_chance, crit_damage, cooldown_reduction)
	adapted.area_scale = area_scale * factor
	adapted.projectile_factor = projectile_factor
	adapted.attack_increased_percent = attack_increased_percent
	return adapted


## Dieselben Werte mit `factor` mal dem Schaden (Überladung). Das Original bleibt unverändert.
func with_damage_factor(factor: float) -> SpellCombatStats:
	var adapted := create(damage * factor, crit_chance, crit_damage, cooldown_reduction)
	adapted.area_scale = area_scale
	adapted.projectile_factor = projectile_factor
	adapted.attack_increased_percent = attack_increased_percent
	return adapted


## Die Werte des Zaubers aus den Endwerten des Charakters (jeweils der begrenzte `total`).
static func from_final_stats(final_stats: FinalStats) -> SpellCombatStats:
	var stats := create(
		final_stats.attack_damage.total,
		final_stats.crit_chance.total,
		final_stats.crit_damage.total,
		final_stats.cooldown_reduction.total
	)
	stats.attack_increased_percent = final_stats.get_attack_increased() * 100.0
	return stats
