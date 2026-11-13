class_name PlayerCombatProfile
extends RefCounted
## Wie stark die Spielfigur beim Kampfstart ist, verglichen mit dem Charakter ohne Ausrüstung (PRD
## Seelenhirte, Abschnitte 4 und 6): Schaden pro Sekunde und maximales Leben, jeweils aus den
## Endwerten (Regel 9) und aus den Grundwerten der `CharacterConfig`. Ein Boss skaliert damit seine
## Ziele und Mechaniken (`EncounterScaling`). Gelesen wird der tatsächliche Stand, keine Annahme
## über Ausrüstung: Die Rechnung stimmt auch, wenn sich die Ausrüstungsregeln ändern. Nach `create`
## nie verändert.
##
## Schaden pro Sekunde = Angriff × (1 + Krit-Chance × (Krit-Schaden − 1)) / Abklingzeit des
## Feuerballs in Sekunden (`Cooldown.calculate_cooldown_ms`).

## Schaden pro Sekunde der Figur mit Ausrüstung.
var damage_per_second: float
## Maximales Leben der Figur mit Ausrüstung.
var max_hp: float
## Schaden pro Sekunde mit den Grundwerten (ohne Ausrüstung).
var base_damage_per_second: float
## Leben mit dem Grundwert (ohne Ausrüstung).
var base_max_hp: float


static func create(dps: float, hp: float, base_dps: float, base_hp: float) -> PlayerCombatProfile:
	assert(base_dps > 0.0 and base_hp > 0.0, "Grundwerte sind größer als 0.")
	var profile := PlayerCombatProfile.new()
	profile.damage_per_second = dps
	profile.max_hp = hp
	profile.base_damage_per_second = base_dps
	profile.base_max_hp = base_hp
	return profile


## Das Profil aus den Endwerten, den Grundwerten (`default_value` der Bereiche) und der
## Basis-Abklingzeit des Feuerballs (`FireballConfig.base_cooldown_s`).
static func from_stats(
	final_stats: FinalStats, character_config: CharacterConfig, fireball_base_cooldown_s: float
) -> PlayerCombatProfile:
	var dps := _damage_per_second(
		final_stats.attack_damage.total,
		final_stats.crit_chance.total,
		final_stats.crit_damage.total,
		final_stats.cooldown_reduction.total,
		fireball_base_cooldown_s
	)
	var base_dps := compute_base_damage_per_second(character_config, fireball_base_cooldown_s)
	return create(dps, final_stats.max_hp.total, base_dps, character_config.max_hp.default_value)


## Schaden pro Sekunde mit den Grundwerten der `CharacterConfig` (ohne Ausrüstung).
static func compute_base_damage_per_second(
	character_config: CharacterConfig, fireball_base_cooldown_s: float
) -> float:
	return _damage_per_second(
		character_config.attack_damage.default_value,
		character_config.crit_chance.default_value,
		character_config.crit_damage.default_value,
		character_config.cooldown_reduction.default_value,
		fireball_base_cooldown_s
	)


## Wie viel mehr Schaden pro Sekunde als ohne Ausrüstung, mindestens 1.
func get_damage_ratio() -> float:
	return maxf(1.0, damage_per_second / base_damage_per_second)


## Wie viel mehr Leben als ohne Ausrüstung, mindestens 1.
func get_hp_ratio() -> float:
	return maxf(1.0, max_hp / base_max_hp)


static func _damage_per_second(
	attack_damage: float,
	crit_chance: float,
	crit_damage: float,
	cooldown_reduction: float,
	base_cooldown_s: float
) -> float:
	var cooldown_s := Cooldown.calculate_cooldown_ms(base_cooldown_s, cooldown_reduction) / 1000.0
	return attack_damage * (1.0 + crit_chance * (crit_damage - 1.0)) / cooldown_s
